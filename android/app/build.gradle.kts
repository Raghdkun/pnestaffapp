import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    // To enable Firebase Cloud Messaging via a google-services.json (instead of
    // firebase_options.dart), uncomment the next line and add the JSON file.
    // id("com.google.gms.google-services")
}

// Release signing. Put the Play upload key in android/key.properties (never
// committed; see android/key.properties.example). Without it, release APKs
// fall back to the debug key so `flutter run --release` still works locally,
// but a release App Bundle (the only thing Play accepts) refuses to build:
// a debug-signed .aab is never uploadable, so failing early beats a confusing
// rejection in Play Console. Flutter hides Gradle warnings, hence a hard stop.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val hasReleaseKeystore = keystoreProperties.getProperty("storeFile") != null

android {
    namespace = "com.pneunited.pnestaffapp"
    // flutter_local_notifications 23, permission_handler 13 and androidx.core
    // 1.19 compile against API 37 (Flutter 3.50 still defaults to 36). This
    // only affects compilation; runtime behaviour follows targetSdk.
    compileSdk = maxOf(37, flutter.compileSdkVersion)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Required by flutter_local_notifications (uses java.time on older APIs).
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.pneunited.pnestaffapp"
        // Firebase needs 23; minSdk 24 is the project floor (see CLAUDE.md).
        minSdk = maxOf(24, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // dev / staging / prod flavors map to the Dart entry points and FlavorConfig.
    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appName"] = "PNE Staff Dev"
        }
        create("staging") {
            dimension = "env"
            applicationIdSuffix = ".staging"
            manifestPlaceholders["appName"] = "PNE Staff Stg"
        }
        create("prod") {
            dimension = "env"
            manifestPlaceholders["appName"] = "PNE Staff"
        }
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

// Only the tasks the build was asked for (`flutter build appbundle` requests
// `bundle<Flavor>Release`), not the internal graph, where APK builds also run
// tasks named bundle*.
val requestsReleaseBundle = gradle.startParameter.taskNames.any { requested ->
    val name = requested.substringAfterLast(':')
    name.startsWith("bundle") && name.endsWith("Release")
}
if (!hasReleaseKeystore && requestsReleaseBundle) {
    throw GradleException(
        "android/key.properties is missing: a release App Bundle must be signed " +
            "with the Play upload key. See docs/RELEASE.md (Android upload key).",
    )
}
