#!/usr/bin/env node
// Runs the Hermes compiler of the app on arm64.
//
// Hermes compiles the JavaScript bundle of release builds. Its Linux compiler only exists
// as x86_64 binary, and the React Native Gradle plugin stops on other architectures with
// "OS not recognized". The Dockerfile installs this script as the compiler in
// REACT_NATIVE_OVERRIDE_HERMES_DIR. It runs the x86_64 binary in the version of the app
// via the emulation of the host (Rosetta or QEMU).
const { spawnSync } = require('node:child_process');
const { existsSync } = require('node:fs');
const path = require('node:path');

const packageDir = (name, from) => {
  try {
    return path.dirname(require.resolve(`${name}/package.json`, { paths: [from] }));
  } catch {
    return undefined;
  }
};

// The Gradle plugin runs the compiler in the root folder of the app
const reactNative = packageDir('react-native', process.cwd());
const hermesCompiler = reactNative && packageDir('hermes-compiler', reactNative);

const hermesc = [
  hermesCompiler && path.join(hermesCompiler, 'hermesc/linux64-bin/hermesc'),
  reactNative && path.join(reactNative, 'sdks/hermesc/linux64-bin/hermesc'), // React Native < 0.83
].find((file) => file && existsSync(file));

if (!hermesc) {
  console.error(`No Hermes compiler found for the React Native app in ${process.cwd()}`);
  process.exit(1);
}

const { status, signal, error } = spawnSync(hermesc, process.argv.slice(2), { stdio: 'inherit' });
if (error || signal) {
  console.error(`${hermesc} failed: ${error ? error.message : signal}`);
  console.error('Check that the host can emulate x86_64, see "Run it on arm64" in the README of the image');
}
process.exit(status ?? 1);
