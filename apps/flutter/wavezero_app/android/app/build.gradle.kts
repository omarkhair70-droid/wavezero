import java.io.FileInputStream
import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseSigning = keystorePropertiesFile.exists()
if (hasReleaseSigning) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.omarkhair.wavezero"
    compileSdk = 36
    ndkVersion = "28.2.13676358"

    defaultConfig {
        applicationId = "com.omarkhair.wavezero"
        minSdk = 26
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        resValue("string", "wavezero_app_label", "WaveZero")
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    // The Flutter plugin creates profile. Keep preview resources and permissions
    // out of the release variant and preserve the original debug install.
    if (System.getenv("WAVEZERO_198X_PREVIEW") == "1") {
        buildTypes.configureEach {
            if (name == "profile") {
                applicationIdSuffix = ".profile198x"
                versionNameSuffix = "-198x-profile"
                resValue("string", "wavezero_app_label", "WaveZero 198X Profile")
            }
        }
        sourceSets.configureEach {
            if (name == "debug" || name == "profile") {
                res.srcDir("src/aperture/res")
                manifest.srcFile("src/aperture/AndroidManifest.xml")
            }
        }
    }

    buildTypes {
        getByName("debug") {
            // Opt-in, side-by-side device acceptance; never replace the Play installation.
            if (System.getenv("WAVEZERO_198X_PREVIEW") == "1") {
                applicationIdSuffix = ".preview198x"
                versionNameSuffix = "-198x-preview"
                resValue("string", "wavezero_app_label", "WaveZero 198X Preview")
            }
        }
        getByName("release") {
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.srcDir("../../../../android/app/src/main/java/com/wavezero/player/playback")
        }
    }
}

flutter {
    source = "../.."
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

dependencies {
    // Keep aligned with apps/android/app/build.gradle.kts. Do not upgrade Media3,
    // AGP, or compileSdk in this Flutter host bootstrap PR.
    val media3Version = "1.6.1"

    implementation("androidx.media3:media3-exoplayer:$media3Version")
    implementation("androidx.media3:media3-exoplayer-hls:$media3Version")
    implementation("androidx.media3:media3-datasource:$media3Version")
    implementation("androidx.media3:media3-session:$media3Version")
    implementation("androidx.media3:media3-transformer:$media3Version")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
}
