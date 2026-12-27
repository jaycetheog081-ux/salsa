# Salsa

Salsa is an Apple ID sideloading app for iOS with a companion a-Shell installer. It signs IPAs with a free Apple ID (or a certificate you import) and installs them on-device — no computer required.

## Components

- **Salsa iOS app** (`Salsa/`): SwiftUI app with Apple ID sign-in (GSA SRP + 2FA + anisette), Keychain credential storage, on-device IPA signing with RorkSign, local HTTPS OTA install (`itms-services`) with a bundled local CA trust profile, and certificate import (`.p12` + `.mobileprovision`). UI uses native grouped lists with a warm terracotta/cream theme.
- **Salsa Installer** (`salsa/`): a-Shell Python installer derived from the MIT-licensed BariStore / siboot X engines. Handles pairing, Apple ID sign-in, certificate/profile creation, IPA signing and installation of the main Salsa app (and other IPAs).
- **Website** (`docs/`): `https://jaycetheog081-ux.github.io/salsa/` with a-Shell install instructions, loopback profile, AltSource JSON and direct-install notes.

## Build the Salsa app

```sh
brew install xcodegen
xcodegen generate
xcodebuild -project Salsa.xcodeproj -scheme Salsa -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=NO \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build
```

CI builds `Salsa-unsigned.ipa` and publishes it to the `latest` GitHub release:
`https://github.com/jaycetheog081-ux/salsa/releases/download/latest/Salsa-unsigned.ipa`

## Install Salsa with a-Shell (Apple ID + pairing)

1. Install a-Shell (or a-Shell mini) and a loopback VPN (Clash Mi with `https://jaycetheog081-ux.github.io/salsa/loopback.yaml`).
2. In a-Shell run:

```sh
curl -fsSL https://jaycetheog081-ux.github.io/salsa/install.sh | sh
```

3. Type `salsa`, choose **Salsa**, sign in with Apple ID, complete 2FA, and pair this iPhone once.

## Direct install

Direct `itms-services` install requires an IPA signed with an enterprise certificate you own or are authorized to use. No third-party enterprise certificate (including the Yonsei Medical certificate) is bundled or used by this project. Sign `Salsa-unsigned.ipa` with your own certificate/profile and host the signed IPA plus `manifest.plist` under `docs/` if you want a direct-install button.

## Credits / License

Salsa's a-Shell installer is derived from [sibootX](https://github.com/iamgasgass/sibootX) and [BariStore](https://github.com/barismd/BariStore) (MIT). Salsa's iOS app uses [RorkSign](https://github.com/rorkai/rork-sign) (Apache-2.0) and [BigInt](https://github.com/attaswift/BigInt) (MIT). See `LICENSE` and `THIRD_PARTY_NOTICES.md`.
