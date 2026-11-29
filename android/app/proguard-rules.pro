# Proguard / R8 Keep & Suppress Rules for Tahrir

# Preserve annotations, attributes, and reflection signatures for DI
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod

# Google ML Kit (Core DI Container, Text Recognition, Barcode Scanning)
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Google Play Services & Firebase Components (Required by ML Kit DI)
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# ONNX Runtime JNI
-keep class ai.onnxruntime.** { *; }
-dontwarn ai.onnxruntime.**

# PDF / Native FFI & Flutter Embedding
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.plugin.**
-dontwarn io.flutter.embedding.**

# Google ML Kit (Core DI Container, Text Recognition, Barcode Scanning)
-keep class com.google.mlkit.** { *; }
-keep class com.google_mlkit_commons.** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }
-dontwarn com.google.mlkit.**
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# AndroidX DataStore / WorkManager / Room (Preferences & Background Jobs)
-keep class androidx.datastore.** { *; }
-keep class androidx.work.** { *; }
-keep class androidx.room.** { *; }

# Tesseract4Android & Leptonica JNI
-keep class cz.adaptech.tesseract4android.** { *; }
-keep class com.googlecode.tesseract.android.** { *; }
-keep class com.googlecode.leptonica.android.** { *; }
-dontwarn cz.adaptech.tesseract4android.**
-dontwarn com.googlecode.tesseract.android.**
-dontwarn com.googlecode.leptonica.android.**

# Google Mobile Ads / Play Billing
-keep class com.android.billingclient.** { *; }
-dontwarn com.android.billingclient.**

# Syncfusion, pdfx & sqflite
-keep class com.syncfusion.** { *; }
-dontwarn com.syncfusion.**
-keep class io.scer.pdfx.** { *; }
-dontwarn io.scer.pdfx.**
-keep class com.tekartik.sqflite.** { *; }
-dontwarn com.tekartik.sqflite.**

# Tahrir Android classes (MainActivity, HomeWidgetProvider, JNI)
-keep class com.tahrir.app.tahrir.** { *; }

# Common reflection/serialization libraries
-dontwarn com.google.gson.**
-dontwarn com.google.protobuf.**

