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
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// Plugins sometimes declare different Java and Kotlin targets (e.g. Java 11 vs
// Kotlin 1.8), which fails with "Inconsistent JVM Target Compatibility".
// After every module is configured, make each Kotlin task copy the target of its
// own Java task. Java settings are never touched (changing them breaks the
// Android classpath). The app module is untouched.
gradle.projectsEvaluated {
    rootProject.subprojects.filter { it.name != "app" }.forEach { sub ->
        sub.tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
            val kotlinTask = this
            val javaName = kotlinTask.name.replace("Kotlin", "JavaWithJavac")
            val javaTask = sub.tasks.findByName(javaName) as? JavaCompile
            if (javaTask != null) {
                kotlinTask.compilerOptions.jvmTarget.set(
                    sub.provider {
                        org.jetbrains.kotlin.gradle.dsl.JvmTarget.fromTarget(javaTask.targetCompatibility)
                    }
                )
            }
        }
    }
}
