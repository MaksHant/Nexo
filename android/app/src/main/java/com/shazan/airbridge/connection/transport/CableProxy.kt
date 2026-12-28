package com.shazan.airbridge.connection.transport

import android.util.Log
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket

/**
 * A small SOCKS5 server on this phone's own loopback, so a computer on the other end of a USB cable can use the
 * phone's internet without any app on either side: the computer asks adb to carry a port over the cable
 * (`adb forward tcp:47652 tcp:47652`) and tells macOS to send its traffic through that proxy.
 *
 * Ordinary SOCKS5 (RFC 1928), no authentication, CONNECT only - the same thing "Every Proxy" and friends do, done
 * here so nothing has to be installed. It listens on 127.0.0.1 only: nothing on the Wi-Fi can reach it.
 *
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

    /** One client: the greeting, one CONNECT, then bytes both ways until either side closes. */
    private fun serve(client: Socket) {
        try {
            client.tcpNoDelay = true
            client.soTimeout = 20_000 // the handshake has to arrive promptly; lifted once the target is connected
            val input = client.getInputStream()
            val out = client.getOutputStream()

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

            val target = Socket()
            try {
                target.tcpNoDelay = true
                target.connect(InetSocketAddress(host, port), 10_000)
            } catch (e: Exception) {
                try { target.close() } catch (_: IOException) {}
                Log.i(TAG, "$host:$port: ${e.message}")
                out.write(byteArrayOf(5, 5, 0, 1, 0, 0, 0, 0, 0, 0)) // connection refused
                out.flush()
                return
            }
            out.write(byteArrayOf(5, 0, 0, 1, 0, 0, 0, 0, 0, 0)) // succeeded
            out.flush()

            client.soTimeout = 0 // from here on the connection lives as long as the browser keeps it
            val up = Thread { pump(input, target.getOutputStream()) }
            up.isDaemon = true
            up.start()
            pump(target.getInputStream(), out)
            try { target.close() } catch (_: IOException) {}
        } catch (_: Exception) {
        } finally {
            try { client.close() } catch (_: IOException) {}
        }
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
