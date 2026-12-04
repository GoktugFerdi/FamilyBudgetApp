package com.family.family_budget_app

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel
import android.util.Log

/**
 * Android NotificationListenerService
 * Sistem seviyesinde tüm bildirimleri alır.
 * Flutter'a yalnızca finansal uygulamalardan gelen bildirimleri iletir.
 * Ham veri hiçbir sunucuya gönderilmez — sadece yerel Flutter kanalına iletilir.
 */
class BudgetNotificationService : NotificationListenerService() {

    companion object {
        private const val TAG = "BudgetNotifService"
        private const val CHANNEL = "com.familybudget.app/notifications"

        // İzin listesi — sadece bu paketlerden gelen bildirimler iletilir
        private val TRUSTED_PACKAGES = setOf(
            "com.garantibbva.retailapp",
            "com.isbankasi.mobilebanking",
            "com.ziraat.ziraatmobil",
            "com.akbank.android.apps.akbank",
            "com.yapikredimobile",
            "tr.com.denizbank.mobildeniz",
            "com.halkbank.mobilebank",
            "com.vkb.mobile",
            "com.ingbank.ing",
            "com.teb.mobilebanking",
            "com.qnbfinansbank.enpara",
            "com.odea.odeabank",
            "com.papara.app"
        )

        // Finansal anahtar kelimeler — bunlardan biri yoksa bildirim drop edilir
        private val FINANCIAL_KEYWORDS = listOf(
            "tl", "₺", "harcama", "ödeme", "odeme", "işlem", "islem",
            "hesabınıza", "hesabiniza", "hesabınızdan", "hesabinizdan",
            "borçlandırıldı", "borclandirildi", "gönderildi", "gonderildi",
            "yatırıldı", "yatirildi", "kartınızdan", "kartinizdan"
        )
    }

    private var flutterChannel: MethodChannel? = null

    override fun onListenerConnected() {
        super.onListenerConnected()
        Log.d(TAG, "Bildirim dinleyici bağlandı.")
        setupFlutterChannel()
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        sbn ?: return
        val pkg = sbn.packageName ?: return

        // 1. İzin listesi kontrolü
        if (pkg !in TRUSTED_PACKAGES) {
            return // Sessizce drop et
        }

        val extras = sbn.notification?.extras ?: return
        val title = extras.getString("android.title") ?: ""
        val body = extras.getCharSequence("android.text")?.toString() ?: ""
        val fullText = "$title $body".lowercase()

        // 2. Finansal anahtar kelime kontrolü
        val isFinancial = FINANCIAL_KEYWORDS.any { kw -> fullText.contains(kw) }
        if (!isFinancial) {
            Log.d(TAG, "Finansal kelime bulunamadı, atlanıyor: $pkg")
            return
        }

        Log.d(TAG, "Finansal bildirim yakalandı: $pkg")

        // 3. Flutter kanalına ilet
        val channel = flutterChannel
        if (channel == null) {
            setupFlutterChannel()
        }

        mainThread {
            flutterChannel?.invokeMethod(
                "onNotification",
                mapOf(
                    "id" to "${sbn.id}_${sbn.postTime}",
                    "package" to pkg,
                    "title" to title,
                    "body" to body
                )
            )
        }
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        // Bildirim kaldırıldığında aksiyon gerekmez
    }

    private fun setupFlutterChannel() {
        try {
            val engine = FlutterEngineCache.getInstance().get("main_engine")
            if (engine != null) {
                flutterChannel = MethodChannel(
                    engine.dartExecutor.binaryMessenger,
                    CHANNEL
                )
                Log.d(TAG, "Flutter kanalı hazır.")
            }
        } catch (e: Exception) {
            Log.e(TAG, "Flutter kanalı kurulamadı: ${e.message}")
        }
    }

    private fun mainThread(block: () -> Unit) {
        android.os.Handler(android.os.Looper.getMainLooper()).post(block)
    }
}
