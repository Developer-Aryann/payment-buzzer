# Flutter Proguard Rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# App native components (Services & Receivers)
-keep class com.example.payment_tracker_app.** { *; }
-keep class * extends android.service.notification.NotificationListenerService { *; }
-keep class * extends android.content.BroadcastReceiver { *; }
-keep class * extends io.flutter.embedding.android.FlutterActivity { *; }

# Flutter TTS plugin & Android TTS engine
-keep class com.eyedeadevelopment.fluttertts.** { *; }
-keep class android.speech.tts.** { *; }
-keepattributes *Annotation*

# Preserve all native method implementations and JNI
-keepclasseswithmembers class * {
    native <methods>;
}

-dontwarn io.flutter.embedding.**
-dontwarn io.flutter.plugin.**
-dontwarn com.eyedeadevelopment.fluttertts.**
