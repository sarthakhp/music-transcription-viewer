# Release builds shrink code with R8. These plugins call each other through
# generated (Pigeon) interfaces and Kotlin coroutines that R8 renames or
# removes, which crashes at runtime with NoSuchMethodError. Debug builds do not
# shrink, so the problem only shows in release.
-keep class io.flutter.plugins.sharedpreferences.** { *; }
-keep class dev.flutter.pigeon.** { *; }
-keep class kotlin.coroutines.Continuation { *; }
