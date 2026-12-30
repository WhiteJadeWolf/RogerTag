# Keep unused ML Kit script warnings quiet
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Prevent R8 from stripping ML Kit Vision & Text Recognition classes
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.vision.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }
-keep class com.google.android.odml.** { *; }
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod

# Prevent R8 from stripping CameraX classes used by the Flutter camera plugin
-keep class androidx.camera.** { *; }
-keepclassmembers class androidx.camera.** { *; }