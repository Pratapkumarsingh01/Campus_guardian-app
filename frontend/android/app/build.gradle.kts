plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.campusguardian.app"

    // ⭐ FIX: Required by camera, maps, geolocator, video_player, etc.
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    defaultConfig {
        applicationId = "com.campusguardian.app"
        minSdk = flutter.minSdkVersion                     // Keep 21 for QR scanner compatibility
        targetSdk = 36                  // ⭐ FIX
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true          // ⭐ Recommended for your big project
    }

    compileOptions {
        // ⭐ Required by QR scanner & modern plugins
        isCoreLibraryDesugaringEnabled = true

        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = "11"
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // ⭐ Required for Java 8+ APIs on old devices
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.3")

    // ⭐ Multidex is needed because your app has many packages
    implementation("androidx.multidex:multidex:2.0.1")
}
