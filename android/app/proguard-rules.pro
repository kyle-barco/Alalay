# google_mlkit_text_recognition (Basahin OCR) references the optional
# Chinese, Devanagari, Japanese and Korean recognizers. Alalay bundles only
# Latin, so R8 must not fail on the missing classes in release builds.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
