# Flutter engine / embedding
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Firebase / Google Play Services (Firestore-style reflection, Cloud Messaging, Mobile Ads)
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# Google Mobile Ads (AdMob) — SDK uses reflection for adapters/mediation
-keep class com.google.android.gms.ads.** { *; }
-keep public class com.google.android.gms.ads.mediation.** { *; }
-dontwarn com.google.android.gms.ads.**

# flutter_local_notifications — uses reflection for scheduled notification receivers
-keep class com.dexterous.** { *; }

# Keep annotations and generic signatures needed by Gson/JSON (Firebase relies on these)
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepattributes InnerClasses

# Kotlin metadata used by reflection-based libraries
-keep class kotlin.Metadata { *; }
-dontwarn kotlin.**

# Flutter's Play Store deferred-components support references Play Core split-install
# classes even though this app doesn't use dynamic feature delivery. Silence R8's
# missing-class errors for them instead of pulling in the (unused) Play Core library.
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**
