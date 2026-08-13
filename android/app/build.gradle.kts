import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val fomoKeystoreProperties = Properties()
val fomoKeystoreFile = rootProject.file("key.properties")
require(fomoKeystoreFile.exists()) {
    "Missing android/key.properties. Restore the private FOMO release signing files before building."
}
fomoKeystoreProperties.load(FileInputStream(fomoKeystoreFile))

android {
    namespace = "com.example.fomo_pantry"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Kept aligned with the Android app already registered in fomo-pantry.
        // Register a new Firebase app first if this ID is changed for a store.
        applicationId = "com.example.fomo_pantry"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = fomoKeystoreProperties["keyAlias"] as String
            keyPassword = fomoKeystoreProperties["keyPassword"] as String
            storeFile = file(fomoKeystoreProperties["storeFile"] as String)
            storePassword = fomoKeystoreProperties["storePassword"] as String
        }
    }

    buildTypes {
        release {
            // Release builds must never fall back to Flutter's debug key.
            signingConfig = signingConfigs.getByName("release")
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
