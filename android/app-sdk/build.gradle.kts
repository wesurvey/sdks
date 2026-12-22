plugins {
    id("com.android.library")
    id("org.jetbrains.kotlin.android")
    id("maven-publish")
    id("signing")
}

val sdkGroup = (findProperty("wesurvey.group") as String?) ?: "cn.wesurvey"
val sdkVersion = (findProperty("wesurvey.version") as String?) ?: "0.1.0"
val sdkRepoUrl = (findProperty("wesurvey.repoUrl") as String?) ?: "https://github.com/wesurvey/wesurvey-android-sdk"

group = sdkGroup
version = sdkVersion

android {
    namespace = "cn.wesurvey.sdk"
    compileSdk = 34
    defaultConfig {
        minSdk = 21
        consumerProguardFiles("consumer-rules.pro")
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }
    kotlinOptions {
        jvmTarget = "1.8"
    }
    publishing {
        singleVariant("release") {
            withSourcesJar()
        }
    }
}

dependencies {
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303")
}

afterEvaluate {
    publishing {
        publications {
            register<MavenPublication>("release") {
                from(components["release"])
                groupId = sdkGroup
                artifactId = "app-sdk"
                version = sdkVersion

                pom {
                    name.set("WeSurvey Android SDK")
                    description.set("WeSurvey App embed SDK for Android.")
                    url.set(sdkRepoUrl)
                    licenses {
                        license {
                            name.set("MIT License")
                            url.set("https://opensource.org/licenses/MIT")
                        }
                    }
                    developers {
                        developer {
                            id.set("wesurvey")
                            name.set("WeSurvey")
                        }
                    }
                    scm {
                        url.set(sdkRepoUrl)
                    }
                }
            }
        }
    }

    val hasSigningKey =
        project.hasProperty("signing.keyId") ||
            System.getenv("ORG_GRADLE_PROJECT_signingKey") != null ||
            project.hasProperty("signingKey")
    if (hasSigningKey) {
        signing {
            val signingKey = findProperty("signingKey") as String?
            val signingPassword = findProperty("signingPassword") as String?
            if (signingKey != null) {
                useInMemoryPgpKeys(signingKey, signingPassword)
            }
            sign(publishing.publications["release"])
        }
    }
}
