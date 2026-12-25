import com.google.firebase.crashlytics.buildtools.gradle.CrashlyticsExtension

plugins {
    id("com.android.application")
    // Reads src/<flavor>/google-services.json.
    id("com.google.gms.google-services")
    // Adds the build ID Crashlytics needs to start, in every flavor.
    id("com.google.firebase.crashlytics")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.flutter_project_structure"
    // flutter_local_notifications needs 37; Flutter's default is still lower.
    compileSdk = maxOf(37, flutter.compileSdkVersion)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Needed by flutter_local_notifications.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.flutter_project_structure"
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

    // App labels are defined in app/src/<flavor>/res/values/strings.xml.
    flavorDimensions += "environment"
    // Release builds upload their R8 mapping only where crashlytics_enabled is true.
    productFlavors {
        create("sit") {
            dimension = "environment"
            applicationId = "com.structure.sit"
            configure<CrashlyticsExtension> { mappingFileUploadEnabled = true }
        }
        create("uat") {
            dimension = "environment"
            applicationId = "com.structure.uat"
            configure<CrashlyticsExtension> { mappingFileUploadEnabled = false }
        }
        create("preprod") {
            dimension = "environment"
            applicationId = "com.structure.preprod"
            configure<CrashlyticsExtension> { mappingFileUploadEnabled = false }
        }
        create("production") {
            dimension = "environment"
            applicationId = "com.structure.mobile"
            configure<CrashlyticsExtension> { mappingFileUploadEnabled = false }
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
