# R8 / Play DEX optimization.
# Prefer plugin consumer rules over package-wide -keep (broad keeps tank the
# Optimization / Obfuscation / Shrinking scores Play Console reports).

# Flutter embedding — keep entry points; do not blanket-keep all of io.flutter.**
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugin.common.** { *; }

# Gson / reflective JSON used by some plugins (safe allowobfuscation where possible)
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepattributes InnerClasses

# Crashlytics / mapping
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# Flutter references Play Core deferred-component APIs; this app does not ship
# those modules. R8 full mode treats the missing classes as errors without these.
-dontwarn com.google.android.play.core.splitcompat.SplitCompatApplication
-dontwarn com.google.android.play.core.splitinstall.SplitInstallException
-dontwarn com.google.android.play.core.splitinstall.SplitInstallManager
-dontwarn com.google.android.play.core.splitinstall.SplitInstallManagerFactory
-dontwarn com.google.android.play.core.splitinstall.SplitInstallRequest$Builder
-dontwarn com.google.android.play.core.splitinstall.SplitInstallRequest
-dontwarn com.google.android.play.core.splitinstall.SplitInstallSessionState
-dontwarn com.google.android.play.core.splitinstall.SplitInstallStateUpdatedListener
-dontwarn com.google.android.play.core.tasks.OnFailureListener
-dontwarn com.google.android.play.core.tasks.OnSuccessListener
-dontwarn com.google.android.play.core.tasks.Task

# google_mobile_ads pulls WorkManager 2.7.0 / Room 2.2.5, whose consumer rule
# keeps RoomDatabase subclasses but not their no-arg constructor. R8 full mode
# (AGP 8+) then strips WorkDatabase_Impl.<init>, Room's reflective
# Class.newInstance() fails, and the app crashes at startup in
# androidx.startup.InitializationProvider (seen in 1.0.364).
-keep class * extends androidx.room.RoomDatabase { <init>(); }
