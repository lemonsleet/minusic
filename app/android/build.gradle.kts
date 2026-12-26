allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Lint only our own app module. Third-party plugins from pub cache (e.g. just_audio 0.10.6)
// declare their own minSdk/opt-in contracts and produce hundreds of lint errors outside our control.
subprojects {
    if (!project.projectDir.toPath().startsWith(rootProject.projectDir.toPath())) {
        pluginManager.withPlugin("com.android.library") {
            tasks.matching { it.name.startsWith("lint") }.configureEach { enabled = false }
        }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

// Only redirect build dirs of in-repo modules; external pub-cache plugin sources live on another drive
// and AGP 9 task path relativization fails across drive roots.
subprojects {
    if (project.projectDir.toPath().startsWith(rootProject.projectDir.toPath())) {
        val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
        project.layout.buildDirectory.value(newSubprojectBuildDir)
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
