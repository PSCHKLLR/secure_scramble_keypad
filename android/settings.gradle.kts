// Used only when configuring this Android project directly. A Flutter host
// includes the plugin as a subproject and supplies its own plugin versions.
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
    plugins {
        id("com.android.library") version "9.3.1"
        id("org.jetbrains.kotlin.android") version "2.4.20"
    }
}

rootProject.name = "secure_scramble_keypad"
