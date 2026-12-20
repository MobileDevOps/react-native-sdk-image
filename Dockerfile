FROM mobiledevops/android-sdk-image:37.0.0 AS common

LABEL maintainer="messeb"

# The image is prepared for new apps of this React Native version. React Native itself
# is an npm dependency of the app, so the image does not contain it.
ENV REACT_NATIVE_VERSION="0.89.1"

# https://nodejs.org/dist/
ENV NODE_VERSION="26.15.1"
ENV NODE_CHECKSUM_AMD64="1866b4e5a0116e006cdffd40c32980429760613406df18fa5e8900efd0a662cd"
ENV NODE_CHECKSUM_ARM64="445cbe20f8dd106dabd470c81bcb0f7758684dac81dc2b68dffcb8af6de927b5"

# Corepack provides Yarn and pnpm in the version of the "packageManager" field of the app
ENV COREPACK_VERSION="0.37.0"
ENV COREPACK_ENABLE_DOWNLOAD_PROMPT="0"

# React Native builds its Gradle plugin with a JDK 17 toolchain, and JDK 17 is the version
# React Native recommends for Android builds
RUN apt-get -qq update \
    && apt-get -qqy --no-install-recommends install openjdk-17-jdk-headless > /dev/null \
    && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/* \
    && ln -s "/usr/lib/jvm/java-17-openjdk-$(dpkg --print-architecture)" /usr/lib/jvm/jdk-17 \
    && update-alternatives --set java "$(readlink -f /usr/lib/jvm/jdk-17/bin/java)" \
    && update-alternatives --set javac "$(readlink -f /usr/lib/jvm/jdk-17/bin/javac)"
ENV JAVA_HOME="/usr/lib/jvm/jdk-17"

# Install Node.js with npm
RUN case "$(dpkg --print-architecture)" in \
    amd64) NODE_ARCH="x64"; NODE_CHECKSUM="$NODE_CHECKSUM_AMD64" ;; \
    arm64) NODE_ARCH="arm64"; NODE_CHECKSUM="$NODE_CHECKSUM_ARM64" ;; \
    *) echo "Unsupported architecture"; exit 1 ;; \
    esac \
    && curl -fsSL "https://nodejs.org/dist/v$NODE_VERSION/node-v$NODE_VERSION-linux-$NODE_ARCH.tar.gz" > /tmp/node.tar.gz \
    && echo "$NODE_CHECKSUM /tmp/node.tar.gz" | sha256sum -c \
    && tar -xzf /tmp/node.tar.gz -C /usr/local --strip-components=1 --no-same-owner \
       --exclude="*/CHANGELOG.md" --exclude="*/LICENSE" --exclude="*/README.md" \
    && rm /tmp/node.tar.gz \
    && npm install --global "corepack@$COREPACK_VERSION" \
    && corepack enable \
    && npm cache clean --force \
    && node --version

# Docker Desktop for Mac can report mounted files with a different case, for example
# React/renderer instead of react/renderer. Clang warns about it, and React Native turns
# warnings into errors. CMake adds these flags to the C++ flags of the app.
ENV CXXFLAGS="-Wno-nonportable-include-path"

# Install the SDK packages that new React Native apps use, so that builds don't download them:
# - the NDK and Build Tools versions that React Native defines for its apps
# - the default Build Tools and CMake versions of the Android Gradle Plugin, which are used
#   by the native modules and the native code of the app
RUN cd /tmp \
    && npm pack --silent "react-native@$REACT_NATIVE_VERSION" \
    && tar -xzf react-native-*.tgz package/gradle/libs.versions.toml \
    && NDK_VERSION="$(sed -n 's/^ndkVersion = "\(.*\)"/\1/p' package/gradle/libs.versions.toml)" \
    && BUILD_TOOLS_VERSION="$(sed -n 's/^buildTools = "\(.*\)"/\1/p' package/gradle/libs.versions.toml)" \
    && test -n "$NDK_VERSION" \
    && test -n "$BUILD_TOOLS_VERSION" \
    && sdkmanager "ndk;$NDK_VERSION" "build-tools;$BUILD_TOOLS_VERSION" \
       "build-tools;36.0.0" "cmake;3.22.1" > /dev/null \
    && rm -rf /tmp/*

FROM common AS image-amd64

# The React Native Gradle plugin doesn't support the Hermes compiler on arm64 Linux hosts.
# hermesc.js explains the workaround.
FROM common AS image-arm64
ENV REACT_NATIVE_OVERRIDE_HERMES_DIR="/opt/hermes"
COPY hermesc.js /opt/hermes/build/bin/hermesc

# BuildKit sets TARGETARCH to the architecture of the image
FROM image-${TARGETARCH}
