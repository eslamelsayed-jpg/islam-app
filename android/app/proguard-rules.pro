# R8 keep rules for the release build.
#
# Flutter turns on R8 minification and resource shrinking for release builds
# (FlutterPlugin.kt sets isMinifyEnabled = true, isShrinkResources = true, and
# adds proguard-android-optimize.txt + flutter_proguard_rules.pro). Neither of
# those covers the notification plugin, and the plugin ships no consumer rules
# of its own, so in a release APK R8 was free to strip the generic signature of
# the anonymous TypeToken subclasses the plugin uses to read back what it has
# stored:
#
#   FlutterLocalNotificationsPlugin.java:508  new TypeToken<ArrayList<NotificationDetails>>() {}
#   ScheduledNotificationReceiver.java:58     new TypeToken<NotificationDetails>() {}
#
# With the Signature attribute gone, Gson throws
# "java.lang.RuntimeException: Missing type parameter" inside
# loadScheduledNotifications(), which is the call behind both
# pendingNotificationRequests() and every scheduled reminder. That is the crash
# the settings test button reported, and the reason no reminder ever fired in a
# release build. Debug builds are not minified, which is why the same code works
# there.

# Gson needs the generic signature and the annotations of the classes it reflects
# over; without these two lines the TypeToken keeps below do not help.
-keepattributes Signature
-keepattributes *Annotation*

# The anonymous TypeToken subclasses, and TypeToken itself. Obfuscation and
# shrinking are still allowed, the signature is what has to survive.
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken

# The plugin's stored model: ScheduledNotification, NotificationDetails and the
# enums around them are serialised by field name, so the names and the no-arg
# constructors have to stay. Keeping the package is cheap; it is a small amount
# of code and it is the only thing that makes the persisted JSON readable.
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# Gson warns about optional java.lang.reflect / javax classes it never touches on
# Android; this keeps the release build quiet about them.
-dontwarn com.google.gson.**
