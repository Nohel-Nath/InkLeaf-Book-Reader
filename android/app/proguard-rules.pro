# R8 / ProGuard rules for release builds. Flutter and its plugins ship their
# own consumer rules; these cover what they leave out.

# Flutter's optional deferred-components classes are not used by this app.
-dontwarn com.google.android.play.core.**

# image_cropper (uCrop) and the HTTP libraries it uses.
-keep class com.yalantis.ucrop.** { *; }
-dontwarn com.yalantis.ucrop.**
-dontwarn okhttp3.**
-dontwarn okio.**

# Keep line numbers in crash reports (the mapping file de-obfuscates them).
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile
