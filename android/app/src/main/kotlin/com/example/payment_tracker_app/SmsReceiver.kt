package com.example.payment_tracker_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony

class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        if (intent?.action == Telephony.Sms.Intents.SMS_RECEIVED_ACTION) {
            try {
                val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
                for (sms in messages) {
                    val body = sms.messageBody ?: continue
                    val sender = sms.originatingAddress ?: "Unknown"
                    val timestamp = sms.timestampMillis
                    MainActivity.sendSmsEvent(context, body, sender, timestamp)
                }
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
    }
}
