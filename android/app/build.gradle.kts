import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

fun metaAdsValue(key: String): String {
    val file = rootProject.file("../meta_ads.xcconfig")
    if (!file.exists()) return ""
    for (line in file.readLines()) {
        val trimmed = line.trim()
        if (trimmed.isEmpty() || trimmed.startsWith("//") || trimmed.startsWith("#")) {
            continue
        }
        val parts = trimmed.split("=", limit = 2)
        if (parts.size == 2 && parts[0].trim() == key) {
            return parts[1].trim()
        }
    }
    return ""
}

fun xmlText(value: String): String {
    return value
        .replace("&", "&amp;")
        .replace("<", "&lt;")
        .replace(">", "&gt;")
}

val metaStrings = file("src/main/res/values/strings.xml")
metaStrings.parentFile.mkdirs()
metaStrings.writeText(
    """
    <?xml version="1.0" encoding="utf-8"?>
    <resources>
        <string name="facebook_app_id">${xmlText(metaAdsValue("FACEBOOK_APP_ID"))}</string>
        <string name="facebook_client_token">${xmlText(metaAdsValue("FACEBOOK_CLIENT_TOKEN"))}</string>
    </resources>
    """.trimIndent() + "\n",
)

android {
    namespace = "com.bananaenglish.app"
    // flutter_pcm_sound requires >= 34; audioplayers_android requires 36.
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.bananaenglish.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            // Play Console DEX optimization (need ≥25% by Feb 2027 when DEX > 10 MB).
            // Without R8, Optimization / Obfuscation / Shrinking report as 0%.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

// RevenueCat pulls purchases-store-amazon, whose consumer ProGuard rules include
// `-dontoptimize` and zero out Play's "Optimization" score for the whole app.
// This app only sells on Google Play — drop Amazon billing.
configurations.configureEach {
    exclude(group = "com.revenuecat.purchases", module = "purchases-store-amazon")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
