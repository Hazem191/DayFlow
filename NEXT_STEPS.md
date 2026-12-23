# Build handoff notes (internal)

Environment installed for this project (workspace box):
- `~/flutter` — Flutter 3.50.3 stable (Dart 3.14.3)
- `~/jdk17` — Temurin JDK 17
- `~/android-sdk` — platform-tools, platforms;android-36 (+35 auto-installed), build-tools;36.0.0

```
export JAVA_HOME=$HOME/jdk17
export ANDROID_SDK_ROOT=$HOME/android-sdk; export ANDROID_HOME=$HOME/android-sdk
export PATH=$HOME/flutter/bin:$JAVA_HOME/bin:$PATH
cd ~/app && flutter build apk --release --target-platform android-arm64 --no-pub
```

`android/gradle.properties` must keep a SMALL heap on a 2 GB machine
(`-Xmx520m`, MaxMetaspace 320m, `kotlin.compiler.execution.strategy=in-process`,
`org.gradle.daemon=false`). The Flutter tool rewrites this file with `-Xmx8G` when it
"upgrades" the project, which guarantees the kernel OOM-kills the Gradle daemon.

Blockers hit and their fixes:
1. Kernel OOM killed the Gradle daemon while the Dart frontend server was running (~1 GB each).
   Mitigated by the small heap; the build still OOMs late (249 s in).
2. `file_picker` 8.x compiled against android-34 while `flutter_plugin_android_lifecycle` needs 36
   → upgraded to `file_picker ^10.3.10`.
3. `flutter_timezone` failed with "Inconsistent JVM Target" → dependency removed; reminders are
   now scheduled as absolute instants (14-day horizon, re-synced on every app open).

Next attempts, in order:
a. Run the AOT step first so it does not overlap Gradle (`flutter assemble ... release_android-arm64`
   or simply run the build twice — the second run reuses AOT output).
b. Fall back to `flutter build apk --debug` (installable, JIT) if release keeps OOMing.
c. Verify with `aapt2 dump badging` + `apksigner verify` (applicationId `com.dayflow.dayflow`,
   label DAYFLOW, minSdk 23, arm64 libs present).
d. Visual check of the main screens before calling it polished.
