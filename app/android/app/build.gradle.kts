// AGP 9 bridge: android.newDsl=false is temporarily required by legacy audio plugin variant APIs.
@file:Suppress("DEPRECATION")

import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keyPropertiesOverride = providers.gradleProperty("minusic.keyProperties").orNull
val keyPropertiesFile = if (keyPropertiesOverride != null) rootProject.file(keyPropertiesOverride) else rootProject.file("key.properties")
val keyProperties = Properties().apply {
    if (keyPropertiesFile.isFile) keyPropertiesFile.inputStream().use { load(it) }
}
val releaseSigningKeys = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val missingReleaseSigningKeys = if (keyPropertiesFile.isFile) {
    releaseSigningKeys.filter { keyProperties.getProperty(it).isNullOrBlank() }
} else {
    releaseSigningKeys
}
val releaseStoreFile = keyProperties.getProperty("storeFile")
    ?.takeIf { it.isNotBlank() }
    ?.let { rootProject.file(it) }
val releaseSigningError: String? = when {
    !keyPropertiesFile.isFile ->
        "Release signing is not configured: missing ${keyPropertiesFile.absolutePath}. Refusing debug-signed release."
    missingReleaseSigningKeys.isNotEmpty() ->
        "Release signing is incomplete in ${keyPropertiesFile.absolutePath}: missing ${missingReleaseSigningKeys.joinToString(", ")}. Refusing debug-signed release."
    releaseStoreFile == null || !releaseStoreFile.isFile ->
        "Release signing keystore not found: ${releaseStoreFile?.absolutePath ?: "<empty>"}. Refusing debug-signed release."
    else -> null
}
val hasReleaseSigning = releaseSigningError == null
// Opt-in local hot-reload debugging (-Pminusic.debugReleaseSigning=true): signs debug builds
// with the release keystore so they can overwrite the installed release app without losing data.
val useReleaseSigningForDebug = providers.gradleProperty("minusic.debugReleaseSigning").orNull.toBoolean()

android {
    namespace = "com.lemonsleet.minusic"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.lemonsleet.minusic"
        minSdk = 26
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = releaseStoreFile
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Never fall back to debug signing: release must use the dedicated keystore.
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
        debug {
            if (useReleaseSigningForDebug) {
                if (!hasReleaseSigning) {
                    throw GradleException("Debug release-signing requested, but release signing is unavailable: $releaseSigningError")
                }
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
    lint {
        // local.properties is gitignored and holds Windows SDK paths; AGP 9 PropertyEscape
        // misreports escaped drive letters even when using its suggested C\:\\ form.
        disable += "PropertyEscape"
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

// Fail release packaging explicitly if release signing is absent: no debug-signed release APK.
val releaseSigningTasks = setOf(
    "validateSigningRelease",
    "packageRelease",
    "packageReleaseBundle",
    "signReleaseBundle",
    "bundleRelease",
)
tasks.matching { it.name in releaseSigningTasks }.configureEach {
    doFirst {
        val error = releaseSigningError
        if (error != null) {
            throw GradleException(error)
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    testImplementation("junit:junit:4.13.2")
}
