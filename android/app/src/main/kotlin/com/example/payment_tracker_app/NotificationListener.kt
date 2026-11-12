package com.example.payment_tracker_app

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class NotificationListener : NotificationListenerService() {
    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        sbn ?: return
        try {
            val notification = sbn.notification ?: return
            val extras = notification.extras ?: return

            val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
            val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
            val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString() ?: ""
            val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString() ?: ""
            val summaryText = extras.getCharSequence(Notification.EXTRA_SUMMARY_TEXT)?.toString() ?: ""

            // Combine text elements to ensure we capture the full payment description.
            // UPI apps (Google Pay, PhonePe, Paytm) commonly store the detailed amount in bigText.
            val contentBuilder = StringBuilder()
            if (text.isNotEmpty()) {
                contentBuilder.append(text)
            }
            if (bigText.isNotEmpty() && !text.contains(bigText)) {
                if (contentBuilder.isNotEmpty()) contentBuilder.append(" ")
                contentBuilder.append(bigText)
            }
            if (subText.isNotEmpty() && !contentBuilder.contains(subText)) {
                if (contentBuilder.isNotEmpty()) contentBuilder.append(" ")
                contentBuilder.append(subText)
            }
            if (summaryText.isNotEmpty() && !contentBuilder.contains(summaryText)) {
                if (contentBuilder.isNotEmpty()) contentBuilder.append(" ")
                contentBuilder.append(summaryText)
            }

            // Also check EXTRA_TEXT_LINES (used by InboxStyle notifications)
            val lines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
            if (lines != null) {
                for (line in lines) {
                    val lineStr = line?.toString() ?: ""
                    if (lineStr.isNotEmpty() && !contentBuilder.contains(lineStr)) {
                        if (contentBuilder.isNotEmpty()) contentBuilder.append(" ")
                        contentBuilder.append(lineStr)
                    }
                }
            }

            val fullText = contentBuilder.toString().trim()
            val packageName = sbn.packageName ?: ""
            val timestamp = sbn.postTime

            if (title.isNotEmpty() || fullText.isNotEmpty()) {
                // Fast-filter at native level to avoid flooding Flutter thread with unrelated notifications
                if (isPotentialPaymentNotification(packageName, title, fullText)) {
                    MainActivity.sendNotificationEvent(this, packageName, title, fullText, timestamp)
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun isPotentialPaymentNotification(pkg: String, title: String, text: String): Boolean {
        val lowerPkg = pkg.lowercase()
        // Known UPI & Banking app package keywords
        if (lowerPkg.contains("paisa.user") ||
            lowerPkg.contains("phonepe") ||
            lowerPkg.contains("paytm") ||
            lowerPkg.contains("bhim") ||
            lowerPkg.contains("bank") ||
            lowerPkg.contains("upi") ||
            lowerPkg.contains("cred") ||
            lowerPkg.contains("amazonpay") ||
            lowerPkg.contains("sms") ||
            lowerPkg.contains("mms") ||
            lowerPkg.contains("messaging")) {
            return true
        }

        // Fast text inspection for payment transaction markers
        val lowerContent = "$title $text".lowercase()
        return lowerContent.contains("credited") ||
               lowerContent.contains("received") ||
               lowerContent.contains("paid you") ||
               lowerContent.contains("sent you") ||
               lowerContent.contains("deposited") ||
               lowerContent.contains("transferred") ||
               lowerContent.contains("payment") ||
               lowerContent.contains("rs.") ||
               lowerContent.contains("inr") ||
               lowerContent.contains("₹")
    }
}
