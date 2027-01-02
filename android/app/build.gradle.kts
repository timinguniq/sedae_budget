import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

fun keysIn(path: String) =
    Properties().apply {
        val file = rootProject.file(path)
        if (file.exists()) file.inputStream().use { load(it) }
    }

// 소셜 로그인 키(docs/social-login.md). 파일이 없으면 빈 값이라 빌드는 되고 로그인만 안 된다.
val socialKeys = keysIn("../social.env")

// 스토어에 올릴 때 쓰는 서명(docs/release.md). 없으면 디버그 서명이라 스토어가 받지 않는다.
val uploadKeys = keysIn("key.properties")

fun uploadKey(name: String) =
    uploadKeys.getProperty(name) ?: error("android/key.properties에 $name 값이 없습니다(docs/release.md).")

android {
    namespace = "com.devjj.platform.sedae"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.devjj.platform.sedae"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["KAKAO_NATIVE_APP_KEY"] =
            socialKeys.getProperty("KAKAO_NATIVE_APP_KEY", "")
    }

    signingConfigs {
        if (!uploadKeys.isEmpty) {
            create("upload") {
                storeFile = file(uploadKey("storeFile"))
                storePassword = uploadKey("storePassword")
                keyAlias = uploadKey("keyAlias")
                keyPassword = uploadKey("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (uploadKeys.isEmpty) "debug" else "upload")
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
    implementation("com.navercorp.nid:oauth:5.12.0")
}
