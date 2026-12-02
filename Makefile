path := ./
params := --console=plain

# One libh3.a per Kotlin/Native target. A static archive records the platform its
# objects were built for, so a simulator archive cannot be linked into a device app.
# Directory names match the Kotlin target names, which build.gradle.kts feeds to
# cinterop as -libraryPath.
buildIosDotA:
	$(MAKE) iosDotA target=iosArm64            sysroot=iphoneos        arch=arm64
	$(MAKE) iosDotA target=iosSimulatorArm64   sysroot=iphonesimulator arch=arm64
	$(MAKE) iosDotA target=iosX64              sysroot=iphonesimulator arch=x86_64
	# Records what these archives were built from, so CI can spot a stale commit.
	./scripts/h3-sources-hash.sh > cinterop/h3/SOURCES.sha256

# Matches the floor Kotlin/Native itself compiles iOS objects for. Without it CMake
# stamps the current SDK version, which makes the linker warn in any app with a
# lower deployment target.
iosMinVersion := 12.0

iosDotA:
	rm -rf build/$(target)
	cmake -S cinterop/h3/cmake -B build/$(target) \
		-DCMAKE_SYSTEM_NAME=iOS \
		-DCMAKE_OSX_SYSROOT=$(sysroot) \
		-DCMAKE_OSX_ARCHITECTURES=$(arch) \
		-DCMAKE_OSX_DEPLOYMENT_TARGET=$(iosMinVersion)
	cmake --build build/$(target)
	mkdir -p cinterop/h3/$(target)
	cp build/$(target)/libh3kmp.a cinterop/h3/$(target)/libh3.a

# Re-vendors the H3 C sources at the version pinned in the H3_VERSION file, and
# regenerates cinterop/h3/headers/h3api.h (which replaces the old copyHeader
# target). On macOS it also runs buildIosDotA, so the .a files stay in step with
# the sources.
updateH3:
	./scripts/update-h3.sh


mavenCentralPublishAndroid:
	./gradlew :androidLibrary:publishAndReleaseToMavenCentral --no-configuration-cache

mavenCentralPublishLib:
	./gradlew :library:publishAndReleaseToMavenCentral --no-configuration-cache


mavenCentralPublish: mavenCentralPublishAndroid mavenCentralPublishLib

# Sets the new version everywhere (see scripts/bump-version.sh), then publishes it,
# so the Pages deploy after the merge finds the artifact on Maven Central.
#   make bumpAndPublish version=0.0.9
bumpAndPublish:
	./scripts/bump-version.sh $(version)
	$(MAKE) mavenCentralPublish

mavenLocalPublish:
	./gradlew publishToMavenLocal

runWasmSample:
	./gradlew :commonSample:wasmJsBrowserDevelopmentRun --continuous

buildWasm:
	./gradlew :commonSample:wasmJsBrowserDistribution $(params)

testWasm:
	./gradlew :library:wasmJsNodeTest $(params)

updateWebDepsLocks:
	./gradlew :kotlinUpgradeYarnLock :kotlinWasmUpgradeYarnLock -PuseLocalLibrary=true --rerun-tasks $(params)