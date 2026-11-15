plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.flutter_wandroid"
    compileSdk = flutter.compileSdkVersion
    // AGP's default build-tools 34.0.0 is not installed here; 35.0.0 is available locally.
    buildToolsVersion = "35.0.0"
    // AGP 8.7 needs an NDK to strip the Flutter engine's .so files in debug builds.
    // Flutter's default is 26.3.11579264 and AGP's fallback is 27.0.12077973, neither
    // of which is installed here and the SDK repository is unreachable. 21.1.6352462
    // is already installed locally and is Flutter's own compatibility baseline.
    ndkVersion = "21.1.6352462"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.flutter_wandroid"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
