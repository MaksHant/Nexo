package com.maks.nexo

import android.app.Activity
import android.app.Application
import android.content.Context
import android.os.Bundle
import com.maks.nexo.app.Notifs
import com.maks.nexo.clipboard.ClipboardSync
import com.maks.nexo.clipboard.bubble.BubbleController
import com.maks.nexo.connection.ConnectionHub
import com.maks.nexo.connection.Identity
import com.maks.nexo.connection.pairing.PairStore
import com.maks.nexo.control.InputRouter
import com.maks.nexo.control.NetHooks
import com.maks.nexo.control.RemoteControlSetup
import com.maks.nexo.transfer.Saver

class NexoApp : Application() {
    override fun onCreate() {
        super.onCreate()
        Identity.init(this)
        if (com.maks.nexo.app.Tv.isTv(this)) com.maks.nexo.connection.session.Protocol.form = "tv"
        PairStore.init(this)
        com.maks.nexo.control.target.ControlGuide.decide(this, usedBefore = !PairStore.isEmpty())
        Notifs.init(this)
        RemoteControlSetup.init(this)
        ConnectionHub.init(this)
        // The "connect through my server" switch, if it is on: announces us on the relay and dials our devices.
        com.maks.nexo.connection.transport.RelayAuto.start(this)
        // Phone notifications / calls on the computer (§13): off until turned on in Settings.
        com.maks.nexo.phone.PhoneRelay.init(this)
        // Input half: routes control messages from PeerBus even before the accessibility service is on.
        InputRouter.install(this)
        // Accessibility services that an update dropped: put back, or one tap to turn on.
        com.maks.nexo.control.accessibility.A11yKeeper.onAppStart(this)
        if (BuildConfig.DEBUG) com.maks.nexo.debug.DebugSend.register(this)
        // OEM gesture switches the trackpad turned off and could not put back (crash / kill).
        com.maks.nexo.control.trackpad.OsGestureGuard.restore(this)
        // Accessibility services off while a UPI app is in front (Paytm refuses to pay otherwise); repairs a pause a kill left.
        com.maks.nexo.payment.PaymentPause.ensureRunning(this)
        NetHooks.clipboardPush = { reason -> ClipboardSync.pushNow(reason) }
        // v1 pinned ws:// URLs are meaningless in v2 (peers are found by id).
        getSharedPreferences("NexoPrefs", Context.MODE_PRIVATE).edit().remove("WS_URLS").apply()
        Thread({ Saver.cleanupStalePending(this) }, "nexo-cleanup").start()
        registerActivityLifecycleCallbacks(BubbleSuppressor)
    }

    /**
     * The bubble must never cover the trackpad or mirror screens (§5). The input half also reports
     * these via [BubbleController.setSuppressed]; this is a lifecycle-based backstop with its own
     * reason key so the two never undo each other.
     */
    private object BubbleSuppressor : ActivityLifecycleCallbacks {
        private fun reason(a: Activity): String? {
            val n = a.javaClass.simpleName
            return if (n == "TrackpadActivity" || n.contains("Mirror")) "ui:$n" else null
        }
        override fun onActivityStarted(a: Activity) { reason(a)?.let { BubbleController.setSuppressed(it, true) } }
        override fun onActivityStopped(a: Activity) { reason(a)?.let { BubbleController.setSuppressed(it, false) } }
        override fun onActivityCreated(a: Activity, b: Bundle?) {}
        override fun onActivityResumed(a: Activity) {}
        override fun onActivityPaused(a: Activity) {}
        override fun onActivitySaveInstanceState(a: Activity, b: Bundle) {}
        override fun onActivityDestroyed(a: Activity) {}
    }
}
