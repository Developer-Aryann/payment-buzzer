package com.example.payment_tracker_app

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.provider.Telephony
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.util.Collections

class MainActivity : FlutterActivity() {
    companion object {
        const val CHANNEL_NAME = "com.example.payment_tracker_app/tracker"
        private const val PREFS_NAME = "payment_tracker_pending_events"
        private const val KEY_PENDING = "pending_list"

        private var methodChannel: MethodChannel? = null
        private val pendingMemoryList = Collections.synchronizedList(mutableListOf<Pair<String, Map<String, Any>>>())

        fun sendSmsEvent(context: Context?, body: String, sender: String, timestamp: Long) {
            val data = mapOf(
                "body" to body,
                "sender" to sender,
                "timestamp" to timestamp
            )
            dispatchOrQueue(context, "onSmsReceived", data)
        }

        fun sendNotificationEvent(context: Context?, pkg: String, title: String, text: String, timestamp: Long) {
            val data = mapOf(
                "package" to pkg,
                "title" to title,
                "text" to text,
                "timestamp" to timestamp
            )
            dispatchOrQueue(context, "onNotificationReceived", data)
        }

        private fun dispatchOrQueue(context: Context?, method: String, data: Map<String, Any>) {
            Handler(Looper.getMainLooper()).post {
                val channel = methodChannel
                if (channel != null) {
                    channel.invokeMethod(method, data)
                } else {
                    pendingMemoryList.add(Pair(method, data))
                    if (context != null) {
                        try {
                            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                            val raw = prefs.getString(KEY_PENDING, "[]") ?: "[]"
                            val arr = JSONArray(raw)
                            val obj = JSONObject(data)
                            obj.put("_method", method)
                            arr.put(obj)
                            prefs.edit().putString(KEY_PENDING, arr.toString()).apply()
                        } catch (e: Exception) {
                            e.printStackTrace()
                        }
                    }
                }
            }
        }

        private fun flushPendingEvents(context: Context?, channel: MethodChannel) {
            // 1. Flush in-memory events
            synchronized(pendingMemoryList) {
                for (item in pendingMemoryList) {
                    channel.invokeMethod(item.first, item.second)
                }
                pendingMemoryList.clear()
            }

            // 2. Flush persistent events from SharedPreferences
            if (context != null) {
                try {
                    val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    val raw = prefs.getString(KEY_PENDING, "[]") ?: "[]"
                    val arr = JSONArray(raw)
                    for (i in 0 until arr.length()) {
                        val obj = arr.getJSONObject(i)
                        val method = obj.optString("_method", "onNotificationReceived")
                        val map = mutableMapOf<String, Any>()
                        val keys = obj.keys()
                        while (keys.hasNext()) {
                            val k = keys.next()
                            if (k != "_method") {
                                map[k] = obj.get(k)
                            }
                        }
                        channel.invokeMethod(method, map)
                    }
                    prefs.edit().remove(KEY_PENDING).apply()
                } catch (e: Exception) {
                    e.printStackTrace()
                }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        methodChannel = channel

        flushPendingEvents(this, channel)

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "readInboxSms" -> {
                    val limit = call.argument<Int>("limit") ?: 100
                    val smsList = readInboxMessages(limit)
                    result.success(smsList)
                }
                "checkSmsPermission" -> {
                    val granted = ContextCompat.checkSelfPermission(
                        this,
                        Manifest.permission.READ_SMS
                    ) == PackageManager.PERMISSION_GRANTED
                    result.success(granted)
                }
                "requestSmsPermissionNative" -> {
                    androidx.core.app.ActivityCompat.requestPermissions(
                        this,
                        arrayOf(
                            Manifest.permission.READ_SMS,
                            Manifest.permission.RECEIVE_SMS
                        ),
                        101
                    )
                    result.success(true)
                }
                "isNotificationListenerActive" -> {
                    val enabledListeners = NotificationManagerCompat.getEnabledListenerPackages(this)
                    result.success(enabledListeners.contains(packageName))
                }
                "openNotificationListenerSettings" -> {
                    try {
                        startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.localizedMessage, null)
                    }
                }
                "openAppSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                            data = Uri.fromParts("package", packageName, null)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.localizedMessage, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun readInboxMessages(limit: Int): List<Map<String, Any>> {
        val list = mutableListOf<Map<String, Any>>()
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_SMS)
            != PackageManager.PERMISSION_GRANTED
        ) {
            return list
        }

        try {
            val cursor = contentResolver.query(
                Telephony.Sms.Inbox.CONTENT_URI,
                arrayOf(
                    Telephony.Sms.Inbox.BODY,
                    Telephony.Sms.Inbox.ADDRESS,
                    Telephony.Sms.Inbox.DATE
                ),
                null,
                null,
                "${Telephony.Sms.Inbox.DATE} DESC LIMIT $limit"
            )

            cursor?.use {
                val bodyIndex = it.getColumnIndex(Telephony.Sms.Inbox.BODY)
                val addressIndex = it.getColumnIndex(Telephony.Sms.Inbox.ADDRESS)
                val dateIndex = it.getColumnIndex(Telephony.Sms.Inbox.DATE)

                while (it.moveToNext()) {
                    val body = if (bodyIndex != -1) it.getString(bodyIndex) ?: "" else ""
                    val sender = if (addressIndex != -1) it.getString(addressIndex) ?: "" else ""
                    val date = if (dateIndex != -1) it.getLong(dateIndex) else 0L

                    list.add(
                        mapOf(
                            "body" to body,
                            "sender" to sender,
                            "timestamp" to date
                        )
                    )
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return list
    }

    override fun onDestroy() {
        methodChannel = null
        super.onDestroy()
    }
}
