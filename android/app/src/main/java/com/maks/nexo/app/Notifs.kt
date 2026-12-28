package com.maks.nexo.app

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import androidx.core.app.NotificationManagerCompat
import com.maks.nexo.MainActivity
import com.maks.nexo.connection.ConnectionHub

object Notifs {
    const val CH_SERVICE = "nexo_service"
    /** The always-running connection service: lowest level, so no status bar icon and folded away at the bottom. */
    const val CH_BACKGROUND = "nexo_background"
    const val CH_XFER = "nexo_transfers"
    const val CH_LIVE = "nexo_transfers_live"
    const val CH_RESULT = "nexo_results"
    const val CH_PAIR = "nexo_pairing"
    const val CH_CONTROL = "nexo_control"

    const val ID_SERVICE = 1
    const val ID_NEARBY_REQUEST = 2
    const val ID_CONTROL_UNAVAILABLE = 3
    const val ID_CALIBRATION = 4

    fun init(ctx: Context) {
        val nm = ctx.getSystemService(NotificationManager::class.java) ?: return
        nm.createNotificationChannels(
            listOf(
                NotificationChannel(CH_SERVICE, ctx.getString(com.maks.nexo.R.string.ch_service), NotificationManager.IMPORTANCE_LOW),
                NotificationChannel(CH_BACKGROUND, ctx.getString(com.maks.nexo.R.string.ch_background), NotificationManager.IMPORTANCE_MIN),
                NotificationChannel(CH_XFER, ctx.getString(com.maks.nexo.R.string.ch_xfer), NotificationManager.IMPORTANCE_LOW),
                // Transfers in progress: pops up once when a transfer starts (no sound), then updates quietly.
                NotificationChannel(CH_LIVE, ctx.getString(com.maks.nexo.R.string.ch_live), NotificationManager.IMPORTANCE_HIGH).apply {
                    setSound(null, null); enableVibration(false)
                },
                NotificationChannel(CH_RESULT, ctx.getString(com.maks.nexo.R.string.ch_result), NotificationManager.IMPORTANCE_DEFAULT),
                NotificationChannel(CH_PAIR, ctx.getString(com.maks.nexo.R.string.ch_pair), NotificationManager.IMPORTANCE_HIGH),
                NotificationChannel(CH_CONTROL, ctx.getString(com.maks.nexo.R.string.ch_control), NotificationManager.IMPORTANCE_DEFAULT),
            )
        )
        // Channel ids used by v1 builds.
        listOf("NexoChannel", "transfer_channel").forEach { nm.deleteNotificationChannel(it) }
    }

    @SuppressLint("MissingPermission")
    fun notify(id: Int, n: Notification) {
        try { NotificationManagerCompat.from(ConnectionHub.app).notify(id, n) } catch (_: SecurityException) {}
    }

    fun cancel(id: Int) = NotificationManagerCompat.from(ConnectionHub.app).cancel(id)

    fun openAppIntent(ctx: Context): PendingIntent = PendingIntent.getActivity(
        ctx, 0,
        Intent(ctx, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
}
