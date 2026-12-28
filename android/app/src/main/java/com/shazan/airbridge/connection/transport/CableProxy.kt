package com.shazan.airbridge.connection.transport

import android.util.Log
import java.io.BufferedInputStream
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import java.net.URI

/**
 * A small proxy on this phone's own loopback, so a computer on the other end of a USB cable can use the phone's
 * internet without any app on either side: the computer asks adb to carry a port over the cable
 * (`adb forward tcp:47652 tcp:47652`) and tells macOS to send its traffic through that proxy.
 *
 * Two protocols on the same port, told apart by the first byte:
 *  - HTTP proxy (what macOS is set to: `CONNECT host:port` for https, and plain `GET http://…` for http). The host
 *    name travels inside the request, so the Mac needs no DNS of its own - the phone resolves it.
 *  - SOCKS5 (RFC 1928, no authentication, CONNECT only), for anything that would rather speak SOCKS.
 *
 * It listens on 127.0.0.1 only: nothing on the Wi-Fi can reach it.
 * Active while the AirBridge service runs ([acquire] / [release]); a phone with no cable attached pays nothing for it.
 */
object CableProxy {
    private const val TAG = "AirBridge.CableProxy"

    /**
     * The port both ends agree on (the computer forwards the same number). Next to the ports AirBridge already uses
     * (§2.2: 47632-47641) and away from the usual proxy ports (1080, 8080, 10808…), so no other proxy app on the
     * phone can already be sitting on it.
     */
    const val PORT = 47652

    @Volatile private var server: ServerSocket? = null
    private var refs = 0

    /** True while the port is open (the service is up). */
    val isListening: Boolean get() = server != null

    @Synchronized fun acquire() { refs++; if (refs == 1) start() }
    @Synchronized fun release() { if (refs > 0) refs--; if (refs == 0) stop() }

    private fun start() {
        if (server != null) return
        val ss = try {
            // 127.0.0.1 itself, not "the loopback address": that one can be ::1, and adb forwards to IPv4.
            ServerSocket().apply {
                reuseAddress = true
                bind(InetSocketAddress(InetAddress.getByName("127.0.0.1"), PORT))
            }
        } catch (e: IOException) {
            Log.w(TAG, "cannot listen on 127.0.0.1:$PORT: ${e.message}")
            return
        }
        server = ss
        Log.i(TAG, "listening on 127.0.0.1:$PORT")
        Thread({ acceptLoop(ss) }, "airbridge-cableproxy").apply { isDaemon = true }.start()
    }

    private fun stop() {
        val ss = server ?: return
        server = null
        try { ss.close() } catch (_: IOException) {}
    }

    private fun acceptLoop(ss: ServerSocket) {
        while (!ss.isClosed) {
            val sock = try { ss.accept() } catch (_: IOException) { break }
            Thread({ serve(sock) }, "airbridge-cableproxy-conn").apply { isDaemon = true }.start()
        }
    }

    /** One client: whichever protocol it starts with, then bytes both ways until either side closes. */
    private fun serve(client: Socket) {
        try {
            client.tcpNoDelay = true
            client.soTimeout = 20_000 // the handshake has to arrive promptly; lifted once the target is connected
            val input = BufferedInputStream(client.getInputStream())
            val out = client.getOutputStream()
            input.mark(1)
            val first = input.read()
            input.reset()
            if (first == 5) socks(client, input, out) else http(client, input, out)
        } catch (_: Exception) {
        } finally {
            try { client.close() } catch (_: IOException) {}
        }
    }

    // ---------------------------------------------------------------- HTTP proxy

    /** `CONNECT host:port` for https, or `GET http://host/path` for http: the host name comes in the request. */
    private fun http(client: Socket, input: InputStream, out: OutputStream) {
        val head = readHead(input) ?: return
        val lines = head.split("\r\n")
        val first = lines[0].split(" ")
        if (first.size < 3) {
            out.write("HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".toByteArray())
            out.flush()
            return
        }
        val method = first[0]
        val target = first[1]

        if (method.equals("CONNECT", ignoreCase = true)) {
            val hostPort = hostAndPort(target, 443) ?: return refuse(out, 400, "Bad Request")
            val target_ = connect(hostPort.first, hostPort.second) ?: return refuse(out, 502, "Bad Gateway")
            out.write("HTTP/1.1 200 Connection established\r\n\r\n".toByteArray())
            out.flush()
            client.soTimeout = 0
            relay(client, input, target_, out)
            return
        }

        // A plain http request: http://host[:port]/path — rewritten to /path and sent to the host itself.
        val url = try { URI(target) } catch (_: Exception) { null }
        val host = url?.host
        if (url == null || host.isNullOrEmpty()) return refuse(out, 400, "Bad Request")
        val port = if (url.port > 0) url.port else 80
        val path = (url.rawPath ?: "/").let { if (it.isEmpty()) "/" else it } + (url.rawQuery?.let { "?$it" } ?: "")
        val target_ = connect(host, port) ?: return refuse(out, 502, "Bad Gateway")

        val rebuilt = StringBuilder()
        rebuilt.append(method).append(' ').append(path).append(' ').append(first[2]).append("\r\n")
        for (line in lines.drop(1)) {
            if (line.isEmpty()) continue
            val lower = line.lowercase()
            // Headers that speak to the proxy, not to the site.
            if (lower.startsWith("proxy-connection:") || lower.startsWith("proxy-authorization:")) continue
            rebuilt.append(line).append("\r\n")
        }
        rebuilt.append("Connection: close\r\n\r\n")
        val toTarget = target_.getOutputStream()
        toTarget.write(rebuilt.toString().toByteArray())
        toTarget.flush()
        client.soTimeout = 0
        relay(client, input, target_, out)
    }

    private fun refuse(out: OutputStream, code: Int, why: String) {
        out.write("HTTP/1.1 $code $why\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".toByteArray())
        out.flush()
    }

    /** The request head, up to the empty line; null when it is not one. */
    private fun readHead(input: InputStream): String? {
        val buf = ByteArrayOutputStream()
        var state = 0
        while (buf.size() < 32 * 1024) {
            val b = input.read()
            if (b < 0) return null
            buf.write(b)
            state = when {
                state == 0 || state == 2 ? (if (b == '\r'.code) state + 1 else 0) : state
                state == 1 ? (if (b == '\n'.code) 2 else if (b == '\r'.code) 1 else 0) : state
                state == 3 ? (if (b == '\n'.code) 4 else 0) : 0
            }
            if (state == 4) return String(buf.toByteArray(), Charsets.ISO_8859_1).trimEnd('\r', '\n')
        }
        return null
    }

    private fun hostAndPort(value: String, defaultPort: Int): Pair<String, Int>? {
        val i = value.lastIndexOf(':')
        if (i <= 0) return null
        val port = value.substring(i + 1).toIntOrNull() ?: return null
        val host = value.substring(0, i).trim('[', ']')
        return if (host.isEmpty()) null else host to port
    }

    // ---------------------------------------------------------------- SOCKS5

    /** SOCKS5 (RFC 1928), no authentication, CONNECT only. */
    private fun socks(client: Socket, input: InputStream, out: OutputStream) {
        // Greeting: version, then the methods the client offers.
        if (input.read() != 5) return
        val count = input.read()
        if (count <= 0) return
        val methods = ByteArray(count)
        readFully(input, methods)
        if (methods.none { it.toInt() == 0 }) {
            out.write(byteArrayOf(5, 0xFF.toByte())) // no method we support
            out.flush()
            return
        }
        out.write(byteArrayOf(5, 0)) // no authentication
        out.flush()

        // Request: version, command, reserved, address type, address, port.
        if (input.read() != 5) return
        val cmd = input.read()
        input.read() // reserved
        val host = when (input.read()) {
            1 -> { val b = ByteArray(4); readFully(input, b); InetAddress.getByAddress(b).hostAddress ?: return }
            3 -> { val n = input.read(); if (n <= 0) return; val b = ByteArray(n); readFully(input, b); String(b, Charsets.UTF_8) }
            4 -> { val b = ByteArray(16); readFully(input, b); InetAddress.getByAddress(b).hostAddress ?: return }
            else -> return
        }
        val port = (input.read() shl 8) or input.read()
        if (cmd != 1) { // only CONNECT; BIND and UDP ASSOCIATE are not something a phone offers
            out.write(byteArrayOf(5, 7, 0, 1, 0, 0, 0, 0, 0, 0))
            out.flush()
            return
        }
        val target = connect(host, port)
        if (target == null) {
            out.write(byteArrayOf(5, 5, 0, 1, 0, 0, 0, 0, 0, 0)) // connection refused
            out.flush()
            return
        }
        out.write(byteArrayOf(5, 0, 0, 1, 0, 0, 0, 0, 0, 0)) // succeeded
        out.flush()
        client.soTimeout = 0
        relay(client, input, target, out)
    }

    // ---------------------------------------------------------------- both ways

    private fun connect(host: String, port: Int): Socket? {
        val target = Socket()
        return try {
            target.tcpNoDelay = true
            target.connect(InetSocketAddress(host, port), 10_000)
            target
        } catch (e: Exception) {
            try { target.close() } catch (_: IOException) {}
            Log.i(TAG, "$host:$port: ${e.message}")
            null
        }
    }

    /** Copies bytes both ways until either side closes, then closes the target. */
    private fun relay(client: Socket, input: InputStream, target: Socket, out: OutputStream) {
        val up = Thread { pump(input, target.getOutputStream()) }
        up.isDaemon = true
        up.start()
        pump(target.getInputStream(), out)
        try { target.close() } catch (_: IOException) {}
        try { client.close() } catch (_: IOException) {}
    }

    private fun pump(from: InputStream, to: OutputStream) {
        val buf = ByteArray(16 * 1024)
        try {
            while (true) {
                val n = from.read(buf)
                if (n < 0) break
                to.write(buf, 0, n)
                to.flush()
            }
        } catch (_: Exception) {
        }
    }

    private fun readFully(input: InputStream, buf: ByteArray) {
        var off = 0
        while (off < buf.size) {
            val n = input.read(buf, off, buf.size - off)
            if (n < 0) throw IOException("short read")
            off += n
        }
    }
}
