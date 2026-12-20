![React Native Docker Image: build React Native apps for Android in any CI or on your own machine](docs/images/social-preview.png)

# Docker image for React Native

[![Build](https://github.com/MobileDevOps/react-native-sdk-image/actions/workflows/staging.yaml/badge.svg)](https://github.com/MobileDevOps/react-native-sdk-image/actions/workflows/staging.yaml)
[![Docker image version](https://img.shields.io/docker/v/mobiledevops/react-native-sdk-image?sort=semver&label=version)](https://hub.docker.com/r/mobiledevops/react-native-sdk-image/tags)
[![Docker pulls](https://img.shields.io/docker/pulls/mobiledevops/react-native-sdk-image)](https://hub.docker.com/r/mobiledevops/react-native-sdk-image)
[![License: MIT](https://img.shields.io/github/license/MobileDevOps/react-native-sdk-image)](LICENSE)

Docker image with Node.js, the Android SDK, the Android NDK, OpenJDK and Gradle, ready to build React Native apps for Android on your machine or in your CI pipeline.

## Quick start

Run this in the root folder of your React Native project:

```sh
docker run --rm -v "$PWD:/home/mobiledevops/app" \
  mobiledevops/react-native-sdk-image:0.89.1 \
  bash -c "npm ci && cd android && ./gradlew assembleRelease"
```

The build output is in your project folder, for example in `android/app/build/outputs/apk/release`. The container runs as `root`, so on a Linux host the created files belong to `root`.

`npm ci` replaces your `node_modules` folder with the packages for Linux. Run it again on your machine if you continue to work there.

## What's inside

| Component | Version |
|---|---|
| Node.js | 26.15.1 LTS |
| npm | 11.21.3 |
| Yarn, pnpm | version of your app, via [Corepack](https://github.com/nodejs/corepack) 0.37.0 |
| OpenJDK | 17 (default), 21, 25 |
| Android NDK | 28.2.13676358 |
| CMake | 3.22.1 |
| Android SDK Build Tools | 37.0.0, 36.1.0, 36.0.0 |
| Base image | [mobiledevops/android-sdk-image:37.0.0](https://github.com/MobileDevOps/android-sdk-image) |

The base image adds Ubuntu 26.04 LTS, Gradle 9.9.4 and the Android SDK platforms 37.2, 37.0, 36.1 and 36. Its [README](https://github.com/MobileDevOps/android-sdk-image#whats-inside) lists all components.

React Native itself is not part of the image, because it is an npm dependency of your app. The image contains the SDK packages that a new app of React Native 0.89.1 uses, so the build doesn't download them.

### Tags

[Image tags](https://hub.docker.com/r/mobiledevops/react-native-sdk-image/tags) follow the [React Native version](https://reactnative.dev/versions) that the image is prepared for. Other React Native versions work too, but may download [additional SDK packages](#add-more-sdk-packages). `latest` points to the most recent release. Use a fixed version in your CI, so that a new release doesn't change your build.

## Use it in your CI

### GitHub Actions

```yaml
# .github/workflows/build.yaml
name: Build

on: push

jobs:
  build:
    runs-on: ubuntu-latest
    container: mobiledevops/react-native-sdk-image:0.89.1
    steps:
      - uses: actions/checkout@v7
      - run: npm ci
      - run: ./gradlew assembleRelease
        working-directory: android
```

[Running jobs in a container](https://docs.github.com/en/actions/how-tos/write-workflows/choose-where-workflows-run/run-jobs-in-a-container)

### GitLab CI/CD

```yaml
# .gitlab-ci.yml
image: mobiledevops/react-native-sdk-image:0.89.1

stages:
  - build

release_build:
  stage: build
  script:
    - npm ci
    - cd android && ./gradlew assembleRelease
```

[Docker executor](https://docs.gitlab.com/runner/executors/docker/)

### CircleCI

```yaml
# .circleci/config.yml
version: 2.1

jobs:
  build:
    docker:
      - image: mobiledevops/react-native-sdk-image:0.89.1
    steps:
      - checkout
      - run:
          name: Install dependencies
          command: npm ci
      - run:
          name: Android build
          command: cd android && ./gradlew assembleRelease

workflows:
  build:
    jobs:
      - build
```

[Docker execution environment](https://circleci.com/docs/guides/execution-managed/using-docker/)

### Travis CI

Travis CI can't run a job directly in a Docker image, so start the container yourself:

```yaml
# .travis.yml
services:
  - docker

script:
  - docker run --rm -v "$PWD:/home/mobiledevops/app" mobiledevops/react-native-sdk-image:0.89.1 bash -c "npm ci && cd android && ./gradlew assembleRelease"
```

[Docker on Travis CI](https://docs.travis-ci.com/user/docker/)

## Use Yarn or pnpm

Corepack is enabled. It runs Yarn and pnpm in the version of the `packageManager` field in your `package.json`:

```sh
docker run --rm -v "$PWD:/home/mobiledevops/app" \
  mobiledevops/react-native-sdk-image:0.89.1 \
  bash -c "yarn install --immutable && cd android && ./gradlew assembleRelease"
```

## Choose the Java version

JDK 17 is the default, because React Native [recommends](https://reactnative.dev/docs/set-up-your-environment) it and builds its Gradle plugin with it. If your app needs a newer version, set `JAVA_HOME`:

| Java | `JAVA_HOME` |
|---|---|
| 17 | `/usr/lib/jvm/jdk-17` (default) |
| 21 | `/usr/lib/jvm/jdk-21` |
| 25 | `/usr/lib/jvm/default-jdk` |

## Add more SDK packages

The image contains the NDK, CMake and Build Tools versions that new React Native apps use. The SDK licenses are already accepted, so the Android Gradle Plugin downloads other versions your app needs during the build.

To avoid the download in every build, create your own image:

```dockerfile
FROM mobiledevops/react-native-sdk-image:0.89.1

RUN sdkmanager "ndk;27.1.12297006" "platforms;android-35"
```

`sdkmanager --list` shows all available packages.

## Run it on arm64

The image is available for `linux/amd64` and `linux/arm64`. Docker selects the right one for your machine.

Some Linux tools only exist for x86_64: the Hermes compiler of React Native, the Android NDK, CMake, and the Android SDK tools `aidl`, `zipalign` and `adb`. The arm64 image contains the libraries for these tools, but your host has to emulate x86_64:

- **Docker Desktop:** works by default.
- **Linux on arm64:** install the emulation once with

  ```sh
  docker run --privileged --rm tonistiigi/binfmt --install amd64
  ```

The React Native Gradle plugin doesn't support the Hermes compiler on arm64 Linux and stops release builds with `OS not recognized`. The arm64 image sets `REACT_NATIVE_OVERRIDE_HERMES_DIR` to a [script](hermesc.js) that runs the compiler of your app, so you don't have to change your project.

## Build on a Mac

Docker Desktop can report the files of a mounted project with a different case, and Clang then stops with `non-portable path to file`. The image turns this warning off with `CXXFLAGS=-Wno-nonportable-include-path`. If you set your own `CXXFLAGS`, add this option.

## Development

| Command | Description |
|---|---|
| `make build` | Builds the image for your machine |
| `make test` | Builds the image and uses it to create and build a [sample app](test/run.sh) |
| `make run` | Opens a shell in the image |
| `make social-preview` | Renders the [image](docs/images/social-preview.html) at the top of this page with Google Chrome |

Every pull request builds and tests the image on amd64 and arm64. Pushing a Git tag publishes the image to Docker Hub.

Contributions are welcome. Please read the [contributing guide](.github/CONTRIBUTING.md) and the [code of conduct](.github/CODE_OF_CONDUCT.md) first. The [changelog](CHANGELOG.md) lists all changes.

## License

[MIT](LICENSE)
