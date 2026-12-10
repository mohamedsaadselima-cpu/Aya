# Flutter & Kotlin rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Ignore missing optional Google Play Services and Play Core classes
-dontwarn com.google.android.play.core.**
-dontwarn io.flutter.embedding.**
-dontwarn com.google.android.gms.**
-dontwarn com.baseflow.geolocator.location.FusedLocationClient
-dontwarn com.baseflow.geolocator.**


# Firebase. firebase_core brings firebase-common in as a runtime dependency, so
# R8 reports firebase-installations referencing FirebaseException as a missing
# class even though the class ships in the APK; the javax.annotation classes are
# compile-time annotations the Firebase libraries never load at runtime.
-dontwarn com.google.firebase.FirebaseException
-dontwarn javax.annotation.**
