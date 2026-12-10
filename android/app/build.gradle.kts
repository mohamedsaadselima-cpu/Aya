import java.util.Properties
import java.net.URI
import java.nio.file.FileSystems
import java.nio.file.Files
import java.nio.file.FileSystem
import java.nio.file.Path

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android Gradle plugin.
    id("dev.flutter.flutter-gradle-plugin")
}

// Load keystore properties for release signing
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(keystorePropertiesFile.inputStream())
}

// Release signing is used only when key.properties is complete AND the keystore file exists.
// Otherwise the release build falls back to the debug signing config. That fallback is for
// local and CI builds only. APKs signed this way must NOT be uploaded to any store.
val releaseKeystoreFile: File? = (keystoreProperties["storeFile"] as String?)
    ?.takeIf { it.isNotBlank() }
    ?.let { rootProject.file(it) }
val hasReleaseSigning: Boolean =
    keystorePropertiesFile.exists() &&
        releaseKeystoreFile?.exists() == true &&
        listOf("storePassword", "keyAlias", "keyPassword").all {
            !(keystoreProperties[it] as String?).isNullOrBlank()
        }

android {
    namespace = "com.quran.aya"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlin {
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
        }
    }


    defaultConfig {
        applicationId = "com.mohamedsaad.alnada"
        minSdk = flutter.minSdkVersion // Android 5.0
        targetSdk = 36 // Android 16
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "distribution"
    productFlavors {
        create("fdroid") {
            dimension = "distribution"
            applicationId = "com.mohamedsaad.alnada"
        }
        create("play") {
            dimension = "distribution"
            applicationId = "com.mohamedsaad.alnada"
        }
    }

    signingConfigs {
        create("release") {
            if (hasReleaseSigning) {
                storeFile = releaseKeystoreFile
                storePassword = keystoreProperties["storePassword"] as String
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            // Never the debug config: the guard below refuses to build a
            // release without the upload key.
            signingConfig = signingConfigs.getByName("release")
        }
    }

    dependenciesInfo {
        includeInApk = false
        includeInBundle = false
    }

    configurations.configureEach {
        if (name.contains("fdroid", ignoreCase = true)) {
            exclude(group = "com.google.android.gms")
            exclude(group = "com.google.android.play")
            exclude(group = "com.google.android.play.core")
        }
    }
}

// A release build without the upload key used to fall back to the debug signing
// config. Google Play rejects a debug-signed bundle only at upload time, after
// the build has been archived and handed over. Fail here instead, before
// anything is produced.
gradle.taskGraph.whenReady {
    val buildingRelease = allTasks.any {
        (it.name.startsWith("assemble") || it.name.startsWith("bundle")) &&
            it.name.contains("Release")
    }
    if (buildingRelease && !hasReleaseSigning) {
        throw org.gradle.api.GradleException(
            "Release signing is not configured: android/key.properties is missing or " +
                "incomplete, or the keystore it points at does not exist. A release " +
                "build would be debug-signed and rejected by Google Play. Set storeFile, " +
                "storePassword, keyAlias and keyPassword in android/key.properties."
        )
    }
}

tasks.matching { it.name.contains("compile", ignoreCase = true) }.configureEach {
    doFirst {
        val flutterCaches = File(System.getProperty("user.home"), ".gradle/caches/modules-2/files-2.1/io.flutter")
        if (flutterCaches.exists()) {
            fileTree(flutterCaches) {
                include("**/*flutter_embedding*.jar")
            }.forEach { jarFile: File ->
            try {
                val uri = URI.create("jar:" + jarFile.toURI().toString())
                val env = mutableMapOf<String, String>()
                val zipFs = FileSystems.newFileSystem(uri, env)
                try {
                    listOf(
                        "/io/flutter/embedding/android/FlutterPlayStoreSplitApplication.class",
                        "/io/flutter/embedding/engine/deferredcomponents/PlayStoreDeferredComponentManager.class",
                        "/io/flutter/embedding/engine/deferredcomponents/PlayStoreDeferredComponentManager\$FeatureInstallStateUpdatedListener.class",
                        "/io/flutter/embedding/engine/deferredcomponents/PlayStoreDeferredComponentManager\$1.class"
                    ).forEach { pathStr ->
                        val p = zipFs.getPath(pathStr)
                        if (Files.exists(p)) {
                            Files.delete(p)
                        }
                    }
                } finally {
                    zipFs.close()
                }
                } catch (e: Exception) {}
            }
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("androidx.media:media:1.7.0")
    // Announcements. Play flavor only, so the fdroid build keeps its promise
    // of shipping no Google Play services: the dependency, the source set and
    // the Firebase values all live behind this one configuration.
    "playImplementation"("com.google.firebase:firebase-messaging:26.0.2")
}
