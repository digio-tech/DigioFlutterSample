# Migration guide — `kyc_workflow`

Step-by-step instructions for partners upgrading an existing integration.

| From version | To version | Why migrate |
|---|---|---|
| **kyc_workflow 2.0.x** <br/> _(any 2.0.x release up to and including 2.0.32 — legacy `buildscript` + `allprojects` integration pattern, Flutter floor ≥ 2.5.0, Kotlin 1.9.24)_ | **kyc_workflow 2.1.0** <br/> _(Built-in Kotlin, Flutter floor ≥ 3.22.0, Dart ≥ 3.4.0, Gradle 9.1.0 / AGP 9.0.1 / KGP 2.3.20 recommended, NDK 28.2.13676358)_ | Flutter 3.47+ will reject older Kotlin Gradle Plugin (KGP) application patterns. This release migrates the plugin to Flutter's [Built-in Kotlin](https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin/for-plugin-authors) convention and permanently clears the `Your app uses the following plugins that apply Kotlin Gradle Plugin (KGP): kyc_workflow` warning. |

---

## Migrating from 2.0.x → 2.1.0

### 0. Who this is for

- You currently depend on `kyc_workflow: ^2.0.x` in your app's `pubspec.yaml`.
- Your Android build follows the **legacy** pattern: top-level `buildscript { classpath ... }` + `allprojects { repositories { ... } }` in `android/build.gradle`.
- You are either (a) hitting the `applies KGP` warning on Flutter 3.47+, or (b) proactively adopting Flutter's future-safe toolchain.

If your Flutter version is **below 3.22**, you cannot upgrade to 2.1.0. Stay on `kyc_workflow: ^2.0.32` — it will keep working and does not emit the KGP warning on your older Flutter.

### 1. Pre-flight check

| Requirement | Why                                                                                                                                     |
|---|-----------------------------------------------------------------------------------------------------------------------------------------|
| Flutter **≥ 3.22.0** | kyc_workflow 2.1.0 bumps the plugin's Flutter floor. Pub will reject kyc_workflow 2.1.0 on older Flutter with a clear resolution error. |
| Dart **≥ 3.4.0** | Aligned with Flutter 3.22.                                                                                                              |
| Android Studio with JDK **17+** | Required for AGP 8.11.1 and above (what Flutter 3.47 itself requires).                                                                  |
| ~2 GB free disk | Fresh Gradle 9.1.0 + AGP 9.0.1 + KGP 2.3.20 downloads if you adopt the recommended toolchain.                                           |

Run `flutter --version` to confirm.

### 2. Bump the plugin version

In **your app's** `pubspec.yaml`:

```yaml
dependencies:
  kyc_workflow: ^2.1.0
```

Run:

```
flutter pub get
```

### 3. Replace your root `android/settings.gradle`

Target content — copy verbatim, adjusting only the `pluginManagement` block if you have local customizations:

```gradle
pluginManagement {
    def flutterSdkPath = {
        def properties = new Properties()
        file("local.properties").withInputStream { properties.load(it) }
        def flutterSdkPath = properties.getProperty("flutter.sdk")
        assert flutterSdkPath != null, "flutter.sdk not set in local.properties"
        return flutterSdkPath
    }()

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id "dev.flutter.flutter-plugin-loader" version "1.0.0"
    id "com.android.application" version "9.0.1" apply false
    id "org.jetbrains.kotlin.android" version "2.3.20" apply false
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
    repositories {
        google()
        mavenCentral()
        maven { url 'https://jitpack.io' }
        maven { url 'https://storage.googleapis.com/download.flutter.io' }
    }
}

include ":app"
```

**Why this exact block:**
- `PREFER_SETTINGS` — Flutter's Gradle plugin auto-injects a project-scoped repo on `:app`. In Gradle's default `PREFER_PROJECT` mode that suppresses every settings-level repository → Digio AARs on `jitpack` fail to resolve.
- `jitpack.io` — required for all Digio SDK AARs (gateway, cvl_esign, sdk_ml_camera, eMudhra_esign, digioStateless, etc.).
- `download.flutter.io` — required for Flutter's embedding AAR when `PREFER_SETTINGS` is active.

### 4. Update `android/app/build.gradle`

Three changes:

**a. Remove the Kotlin plugin ID from the top-level `plugins { }` block.**

```diff
 plugins {
     id "com.android.application"
-    id "kotlin-android"
-    // or
-    id "org.jetbrains.kotlin.android"
     id "kotlin-kapt"               // keep — needed for dataBinding
     id "dev.flutter.flutter-gradle-plugin"
 }
```

**b. Add `ndkVersion` to match the Digio AAR requirement.**

```groovy
android {
    namespace = "<your.app.namespace>"
    compileSdk = 36
    ndkVersion = "28.2.13676358"   // ADD THIS LINE
    ...
}
```

**c. Keep `kotlinOptions { jvmTarget = '17' }`.**

Flutter's Built-in Kotlin guide tells you to delete this block. **Don't delete it yet.** On KGP 2.3.20 the default `jvmTarget` is **21**, which will mismatch your `compileOptions` at 17 and the build will fail with `Inconsistent JVM Target Compatibility`. Remove this only when you also bump `compileOptions` to Java 21.

### 5. Delete the legacy top-level `android/build.gradle` blocks

Your project-level `android/build.gradle` likely still has these legacy blocks:

```gradle
buildscript {
    ext.kotlin_version = "1.9.24"
    dependencies {
        classpath("com.android.tools.build:gradle:8.4.0")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlin_version")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
        maven { url 'https://jitpack.io' }
        maven {
            url = uri("https://pkgs.dev.azure.com/eMudhraTrustService/.../v1")
        }
    }
}
```

**Delete both blocks entirely.** Keep only `rootProject.buildDir`, `subprojects { ... }`, and the `clean` task. After migration, `android/build.gradle` should look like:

```gradle
rootProject.buildDir = '../build'
subprojects {
    project.buildDir = "${rootProject.buildDir}/${project.name}"
}
subprojects {
    project.evaluationDependsOn(':app')
}

tasks.register("clean", Delete) {
    delete rootProject.buildDir
}
```

> Keeping the legacy `buildscript` or `allprojects` blocks will re-trigger the `applies KGP` warning Flutter will hard-fail on. These must go.

### 6. Delete the dead eMudhra Azure Maven feed

If your root `build.gradle` or `settings.gradle` contains:

```gradle
maven {
    url = uri("https://pkgs.dev.azure.com/eMudhraTrustService/.../v1")
}
```

**Remove it.** eMudhra eSign now ships as `com.github.digio-tech:eMudhra_esign:v1.0.7` on jitpack (the plugin pulls it transitively). The Azure feed was for the old `com.emudhra:esign:1.0.0-SNAPSHOT` which is no longer used.

### 7. Verify

```
cd android && ./gradlew clean && cd ..
flutter clean
flutter pub get
flutter build apk --debug
```

**What a successful build looks like:**
```
Running Gradle task 'assembleDebug'...  22.8s
✓ Built build/app/outputs/flutter-apk/app-debug.apk
```

Zero `applies KGP` warnings. Zero `allprojects { repositories {} }` deprecation warnings.

### 8. Run on a physical device

Exercise the KYC journey end-to-end:

- Document capture + Selfie (camera + ML face detection)
- eMudhra eSign flow (highest regression risk for this release)
- Protean eSign
- CVL eSign + biometric
- Stateless UPI selfie
- Gateway WebView events

Watch logcat for any `UnsatisfiedLinkError`, `ClassNotFoundException: com.github.digio-tech.*`, or `NoSuchMethodError` — these would indicate a toolchain regression. We verified the full journey on a physical device before shipping; partners on recommended toolchain should see parity.

---

## Troubleshooting

### `Could not find com.github.digio-tech:gateway` (or any Digio AAR)

Your `settings.gradle` is missing `maven { url 'https://jitpack.io' }` inside `dependencyResolutionManagement`, **or** you forgot `PREFER_SETTINGS`. Re-copy the Step 3 block.

### `Could not find io.flutter:flutter_embedding_debug`

Your `settings.gradle` is missing `maven { url 'https://storage.googleapis.com/download.flutter.io' }` inside `dependencyResolutionManagement`. Add it.

### `Your project's Kotlin version (2.2.10) is lower than Flutter's minimum supported version of 2.2.20`

AGP 9.0.1 bundles Kotlin 2.2.10 which is below Flutter 3.47's floor. You removed the `id "org.jetbrains.kotlin.android"` version pin from `settings.gradle`. Keep the pin (with `apply false`) — it sets the version AGP uses without triggering the `applies KGP` warning.

### `Inconsistent JVM Target Compatibility`

Your `compileOptions` are Java 17 but Kotlin fell back to its default of JVM 21. Restore `kotlinOptions { jvmTarget = '17' }` to your `android/app/build.gradle`.

### `Your project's Android Gradle Plugin version (X.Y.Z) is lower than Flutter's minimum...`

You're on an AGP below Flutter 3.47's hard floor (8.11.1). Either upgrade AGP to 9.0.1 (recommended) or at least 8.11.1, or downgrade Flutter.

### `Android NDK 28.2.13676358 is required but 28.0.X is installed`

Add `ndkVersion = "28.2.13676358"` to `android { ... }` in your `app/build.gradle`. First-time build will download the NDK (~1 GB).

### `No space left on device` during dex

Clean old Gradle caches:

```
rm -rf ~/.gradle/caches/8.9 ~/.gradle/caches/8.11 ~/.gradle/caches/8.14
flutter clean
```

Free at least 5 GB before retrying.

---

## Rollback

If kyc_workflow 2.1.0 doesn't work for your setup, and you need to buy time, pin:

```yaml
dependencies:
  kyc_workflow: 2.0.32
```

2.0.32 is the last pre-migration release. It includes the eMudhra v1.0.7 switch and the Digio BOM v1.0.93 R8 fixes, but keeps the legacy `buildscript` + `allprojects` integration. It will keep working on Flutter 3.46 and earlier. On Flutter 3.47+, you will continue to see the `applies KGP` warning until you migrate.

---
