# Copilot Instructions

## Project Overview

Docker image to build the Android version of React Native apps, published as `mobiledevops/react-native-sdk-image` on Docker Hub. It extends `mobiledevops/android-sdk-image`; `flutter-sdk-image` is the sibling project with the same structure.

## Conventions

- Keep the image the same for amd64 and arm64 users. Differences belong into the `image-amd64` and `image-arm64` stages.
- Pin every version. Verify downloads with a checksum.
- React Native is not installed in the image. `REACT_NATIVE_VERSION` only selects the NDK and Build Tools versions and the version of the test app.
- Don't install files that builds need into `$HOME`: GitHub Actions sets another `HOME` in job containers.

## Testing

- `make test` builds the image, creates a new React Native app in it and builds a debug and a release APK
- The test fails if the build downloads SDK packages. Add them to the Dockerfile.

## Important Context

- The Hermes compiler, the NDK and CMake are x86_64 binaries and run via emulation on arm64. `hermesc.js` explains the workaround for the React Native Gradle plugin.
- The Git tag of a release is the image tag and has to be the React Native version.
- The version numbers are repeated in `README.md`.
