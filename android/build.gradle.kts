allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
    
    // Disable problematic tasks for packages with Java version issues
    val problematicPackages = listOf(
        "android_intent_plus",
        "camera_android_camerax", 
        "flutter_plugin_android_lifecycle",
        "url_launcher_android",
        "sensors_plus",
        "webview_flutter_android"
    )
    
    if (project.name in problematicPackages) {
        tasks.configureEach {
            if (name.contains("lint", ignoreCase = true) || 
                name.contains("UnitTest", ignoreCase = true) ||
                name.contains("LintModel", ignoreCase = true)) {
                enabled = false
            }
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
