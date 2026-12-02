import com.android.build.api.dsl.CommonExtension
import org.gradle.kotlin.dsl.assign
import org.gradle.kotlin.dsl.withType
import org.jetbrains.kotlin.gradle.tasks.KotlinCompilationTask
import kotlin.apply
import kotlin.jvm.java
import org.jetbrains.kotlin.gradle.targets.js.yarn.YarnLockMismatchReport
import org.jetbrains.kotlin.gradle.targets.wasm.yarn.WasmYarnPlugin
import org.jetbrains.kotlin.gradle.targets.wasm.yarn.WasmYarnRootExtension

plugins {
    alias(libs.plugins.androidApplication) apply false
    alias(libs.plugins.androidLibrary) apply false
    alias(libs.plugins.composeMultiplatform) apply false
    alias(libs.plugins.composeCompiler) apply false
    alias(libs.plugins.kotlinMultiplatform) apply  false
    alias(libs.plugins.androidKmpLibrary) apply false
    alias(libs.plugins.vanniktech.mavenPublish) apply false
}

// The committed kotlin-js-store/wasm/yarn.lock is generated with useLocalLibrary=true.
// With useLocalLibrary=false (Pages deploy) commonSample pulls the published library,
// whose older h3-js pin can never match that lock, so only warn there.
if (!providers.gradleProperty("useLocalLibrary").orNull.toBoolean()) {
    plugins.withType<WasmYarnPlugin> {
        the<WasmYarnRootExtension>().yarnLockMismatchReport = YarnLockMismatchReport.WARNING
    }
}

subprojects {
    afterEvaluate {
        tasks.withType(KotlinCompilationTask::class).configureEach {
            compilerOptions {
//                optIn.add("kotlin.RequiresOptIn")
            }
        }
//        extensions.findByType(CommonExtension::class.java)?.apply {
//            compileOptions.sourceCompatibility = JavaVersion.VERSION_21
//            compileOptions.targetCompatibility = JavaVersion.VERSION_21
//        }
    }
}