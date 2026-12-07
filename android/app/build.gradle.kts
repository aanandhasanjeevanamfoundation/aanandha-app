import java.util.Properties

plugins {
    id("com.android.application")
    // Firebase / Google services. Reads android/app/google-services.json.
    id("com.google.gms.google-services")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The release key: android/key.properties (kept private) points at the keystore.
val keyProps = Properties()
val keyFile = rootProject.file("key.properties")
if (keyFile.exists()) keyFile.inputStream().use { keyProps.load(it) }

android {
    // The code package stays as it is; only the app's store ID below is new.
    namespace = "com.example.as_foundation_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Needed by flutter_local_notifications (scheduled alarms).
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // The ID of the app on Google Play. It can never be changed after
        // the first upload.
        applicationId = "asfoundation.app.com"
        
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // From version: in pubspec.yaml (1.0.0+1 = versionName 1.0.0, code 1).
        // Raise the number after the + for every new upload to Google Play.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Compressed native files keep the APK smaller.
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    signingConfigs {
        create("release") {
            if (keyFile.exists()) {
                keyAlias = keyProps["keyAlias"] as String
                keyPassword = keyProps["keyPassword"] as String
                storeFile = file(keyProps["storeFile"] as String)
                storePassword = keyProps["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Signed with the release key (falls back to debug if it is missing).
            signingConfig = if (keyFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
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

    // Firebase: the BoM keeps all Firebase library versions in sync.
    implementation(platform("com.google.firebase:firebase-bom:35.2.0"))
    implementation("com.google.firebase:firebase-analytics")

}
