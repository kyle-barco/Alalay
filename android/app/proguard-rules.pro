# google_mlkit_text_recognition (Basahin OCR) references the optional
# Chinese, Devanagari, Japanese and Korean recognizers. Alalay bundles only
# Latin, so R8 must not fail on the missing classes in release builds.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# ML Kit initialises its recognizers by reflection: the merged manifest names
# com.google.mlkit.vision.text.internal.TextRegistrar (and the common/vision
# registrars) under a <meta-data> tag and the component runtime instantiates
# them by no-arg constructor. The library's own rule keeps the registrar class
# but says nothing about its members, so R8 strips the <init>() it never sees
# called. TextRecognition.getClient() then fails in release only (debug skips
# R8) and every Basahin scan reports "Hindi ko po mabasa". Keep the constructor
# on every ComponentRegistrar.
-keep class * implements com.google.firebase.components.ComponentRegistrar { <init>(); }
