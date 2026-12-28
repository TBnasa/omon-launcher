# Flutter Gradle Plugin provides core embedding keep rules automatically.
# Keep MainActivity entry point for Android launcher & MethodChannel reflection.
-keep class com.omon.omon_launcher.MainActivity { *; }
-dontwarn io.flutter.embedding.**
