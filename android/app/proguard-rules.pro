# ML Kit text recognition chỉ dùng bộ chữ Latin; các bộ chữ khác được plugin
# khai báo compileOnly nên R8 cần bỏ qua khi build release.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_** { *; }
