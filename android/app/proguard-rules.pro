# R8 rules for release builds.
#
# Flutter and the Firebase libraries bring their own rules. These cover the
# one plugin that reads and writes its saved notifications by reflection:
# the daily reminder.
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken

# Keep readable stack traces in crash reports.
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile
