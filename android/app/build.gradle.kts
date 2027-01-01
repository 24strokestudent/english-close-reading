plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

val keystorePath = System.getenv("KEYSTORE_PATH")?.trim().orEmpty()
val keystorePassword = System.getenv("KEYSTORE_PASSWORD").orEmpty()
val keyAliasEnv = System.getenv("KEY_ALIAS")?.trim().orEmpty()
val keyPassword = System.getenv("KEY_PASSWORD").orEmpty()
val hasReleaseSigning = keystorePath.isNotEmpty() &&
    keystorePassword.isNotEmpty() &&
    keyAliasEnv.isNotEmpty() &&
    keyPassword.isNotEmpty()

android {
    namespace = "com.zhenghaotian.closereading"
    compileSdk = 34

    defaultConfig {
        applicationId = "com.zhenghaotian.closereading"
        applicationIdSuffix = ".preview"
        minSdk = 26
        targetSdk = 34
        versionCode = 5
        versionName = "1.1.0-preview.1"
        ndk {
            abiFilters += listOf("arm64-v8a", "armeabi-v7a", "x86_64")
        }
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = file(keystorePath)
                storePassword = keystorePassword
                keyAlias = keyAliasEnv
                this.keyPassword = keyPassword
            }
        }
    }

    buildTypes {
        release {
            isDebuggable = false
            isMinifyEnabled = false
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
        debug {
            isDebuggable = true
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }
    buildFeatures {
        compose = true
    }
    composeOptions {
        kotlinCompilerExtensionVersion = "1.5.14"
    }
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }
}

dependencies {
    val composeBom = platform("androidx.compose:compose-bom:2024.06.00")
    implementation(composeBom)
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-tooling-preview")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-extended")
    implementation("androidx.activity:activity-compose:1.9.1")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.8.4")
    implementation("androidx.lifecycle:lifecycle-viewmodel-compose:2.8.4")
    debugImplementation("androidx.compose.ui:ui-tooling")
}
