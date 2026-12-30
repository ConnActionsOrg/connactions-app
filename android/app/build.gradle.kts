import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val chave = Properties()
val arquivoChave = rootProject.file("key.properties")
if (arquivoChave.isFile) arquivoChave.inputStream().use { chave.load(it) }

android {
    namespace = "app.connactions_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "app.connactions"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (arquivoChave.isFile) {
            create("piloto") {
                storeFile = rootProject.file(chave.getProperty("storeFile"))
                storePassword = chave.getProperty("storePassword")
                keyAlias = chave.getProperty("keyAlias")
                keyPassword = chave.getProperty("keyPassword")
            }
        }
    }
    flavorDimensions += "ambiente"
    productFlavors {
        create("homologacao") {
            dimension = "ambiente"
            isDefault = true
        }
        create("local") {
            dimension = "ambiente"
            applicationIdSuffix = ".dev"
        }
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("piloto")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

tasks.matching { it.name.startsWith("pre") && it.name.endsWith("ReleaseBuild") }.configureEach {
    doFirst {
        check(arquivoChave.isFile) { "Configure android/key.properties para assinar a versão de distribuição." }
    }
}

flutter {
    source = "../.."
}
