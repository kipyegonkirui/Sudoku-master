# Release builds trim unused code (R8). WorkManager, which the Google Mobile Ads
# library starts at app launch, creates its Room database by reflection, so the
# trimmer must keep these classes or the app crashes before the first screen:
#   "Failed to create an instance of androidx.work.impl.WorkDatabase"
-keep class androidx.work.** { *; }
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class androidx.room.** { *; }
-dontwarn androidx.work.**
