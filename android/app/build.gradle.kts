import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
}

// Release signing. The key lives outside the repository. A build finds it in
// android/key.properties (on the owner's PC) or in environment variables (in
// the release workflow). With neither, release builds fall back to the debug
// key so that CI and contributors can still build; the release workflow
// refuses such an APK.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

fun signingValue(property: String, variable: String): String? =
    keyProperties.getProperty(property)?.takeIf { it.isNotBlank() }
        ?: System.getenv(variable)?.takeIf { it.isNotBlank() }

val releaseStoreFile = signingValue("storeFile", "MINDMATE_KEYSTORE")
val releaseStorePassword = signingValue("storePassword", "MINDMATE_KEYSTORE_PASSWORD")
val releaseKeyAlias = signingValue("keyAlias", "MINDMATE_KEY_ALIAS")
val releaseKeyPassword = signingValue("keyPassword", "MINDMATE_KEY_PASSWORD")
val hasReleaseKey = listOf(
    releaseStoreFile, releaseStorePassword, releaseKeyAlias, releaseKeyPassword,
).all { it != null }

android {
    namespace = "io.github.siddhant17codes.mindmate"
    compileSdk = 35
    ndkVersion = "27.0.12077973"

    compileOptions {
        // Needed by the reminder notifications plugin.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = "11"
    }

    defaultConfig {
        applicationId = "io.github.siddhant17codes.mindmate"
        minSdk = 23
        targetSdk = 33
        // Both come from `version:` in pubspec.yaml (1.0.0+1), the one place
        // the version is kept.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(releaseStoreFile!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        getByName("release") {
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                logger.warn("No release key found: signing with the debug key.")
                signingConfigs.getByName("debug")
            }
            // Shrink and obfuscate the Java and Kotlin side, and drop unused
            // resources: a smaller, harder-to-read APK.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation(platform("com.google.firebase:firebase-bom:33.13.0"))
    implementation("com.google.firebase:firebase-firestore")
    implementation("com.google.firebase:firebase-auth")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}