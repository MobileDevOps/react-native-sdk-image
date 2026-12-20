# Contributing

Thank you for your interest in contributing! Please follow the [code of conduct](CODE_OF_CONDUCT.md).

## Development setup

You need Docker and `make`.

1. Fork and clone the repository
2. Create a branch from `master`
3. Build the image and the sample app: `make test`

## Update the versions

1. Set `REACT_NATIVE_VERSION` in the [Dockerfile](../Dockerfile) to the new [React Native version](https://www.npmjs.com/package/react-native). The build reads the matching NDK and Build Tools versions from the npm package.
2. Set `NODE_VERSION` to the newest LTS version that React Native supports, and both checksums to the `linux-x64.tar.gz` and `linux-arm64.tar.gz` values of `https://nodejs.org/dist/v<version>/SHASUMS256.txt`.
3. Run `make test`. It fails if the build of a new app downloads SDK packages that are missing in the image.
4. Update the versions in `README.md` and `CHANGELOG.md`.

## Pull requests

- Discuss larger changes in an issue first
- Add your change to `CHANGELOG.md` under `[Unreleased]`
- The image has to build and pass the test on amd64 and arm64

## Release

Maintainers push a Git tag with the React Native version, for example `0.89.1`. The release workflow publishes the image with this tag and as `latest` to Docker Hub.
