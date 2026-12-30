// Phần Android của gói chung: phát âm thanh ngắn. Viết bằng Java để không kéo thêm Kotlin vào app.
group = "com.tsumind.gamekit"
version = "1.0"

plugins {
    id("com.android.library")
}

android {
    namespace = "com.tsumind.gamekit"
    compileSdk = flutter.compileSdkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        minSdk = 24
    }
}
