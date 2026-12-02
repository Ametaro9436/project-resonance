import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val signingPropertiesFile = rootProject.file("key.properties")
val releaseSigningProperties = if (signingPropertiesFile.exists()) {
    Properties().apply { signingPropertiesFile.inputStream().use { load(it) } }
} else {
    null
}

android {
    namespace = "com.example.my_music_player"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.tonexa.music"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseSigningProperties != null) {
            val properties = releaseSigningProperties
            fun requiredProperty(name: String): String =
                properties.getProperty(name)?.takeIf { it.isNotBlank() }
                    ?: error("Missing $name in android/key.properties")

            create("release") {
                keyAlias = requiredProperty("keyAlias")
                keyPassword = requiredProperty("keyPassword")
                storeFile = rootProject.file(requiredProperty("storeFile"))
                storePassword = requiredProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Without local key.properties, private CI audit builds fall back to debug signing.
            signingConfig = signingConfigs.getByName(
                if (releaseSigningProperties != null) "release" else "debug"
            )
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
