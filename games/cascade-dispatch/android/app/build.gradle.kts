plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseBuildRequested =
    gradle.startParameter.taskNames.any { taskName ->
        taskName.contains("release", ignoreCase = true)
    }
val unsignedReleaseRequested =
    providers.gradleProperty("gfUnsignedRelease").orNull == "true"
if (releaseBuildRequested && !unsignedReleaseRequested) {
    throw GradleException(
        "Direct Gradle release signing is disabled. Games Factory compiles an " +
            "explicitly unsigned AAB before an isolated signing job; invoke that " +
            "workflow through ./tool/gf.",
    )
}

android {
    namespace = "com.polarthread.cascade_dispatch"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // This proposed package has no release authority while the game
        // manifest remains publishing-ineligible and the contract is inactive.
        applicationId = "com.polarthread.cascade_dispatch"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    androidResources {
        noCompress += "wav"
    }

    buildTypes {
        release {
            // Release credentials never enter Gradle or the normal runner.
            signingConfig = null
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
