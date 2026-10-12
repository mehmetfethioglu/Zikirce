# Keep AndroidX WorkManager and Room Database for R8 Release shrinker
-keep class androidx.work.** { *; }
-keep class androidx.work.impl.** { *; }
-keep class androidx.room.** { *; }
-keep class com.google.android.gms.ads.** { *; }
-dontwarn androidx.work.**
-dontwarn androidx.room.**
