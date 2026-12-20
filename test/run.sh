#!/bin/bash
# Runs inside the image: checks the tools and builds a new React Native sample app.
set -euo pipefail

uname -m
java -version
java -version 2>&1 | grep 'version "17\.'
node --version
npm --version
yarn --version
pnpm --version
sdkmanager --list_installed

cd "$HOME/app"
npx --yes @react-native-community/cli@latest init Sample \
  --version "$REACT_NATIVE_VERSION" --pm npm --skip-git-init
cd Sample/android
./gradlew --no-daemon assembleDebug assembleRelease "$@" 2>&1 | tee /tmp/build.log
test -s app/build/outputs/apk/debug/app-debug.apk
test -s app/build/outputs/apk/release/app-release.apk

# The release app has to contain the JavaScript bundle, compiled to Hermes bytecode
unzip -p app/build/outputs/apk/release/app-release.apk assets/index.android.bundle > /tmp/index.android.bundle
MAGIC="$(od -An -N4 -tx1 /tmp/index.android.bundle | tr -d ' ')"
test "$MAGIC" = "c61fbc03"

# The image has to contain all SDK packages of a new app
if grep -E "^(Preparing \"Install|Installing) " /tmp/build.log; then
  echo "The build downloaded SDK packages that are missing in the image" >&2
  exit 1
fi
echo "Sample app built successfully"
