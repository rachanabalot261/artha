# Release builds are shrunk. SQLCipher's native code looks up its Java classes
# by name, so they have to stay. Flutter's Gradle plugin reads this file by itself.
-keep class net.zetetic.** { *; }
