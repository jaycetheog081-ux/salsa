# Third-Party Notices

This repository redistributes and builds upon open-source projects under the MIT License. All credit for the core iOS pairing, provisioning, signing, tunnel, and UI architecture belongs to the upstream authors listed below.

## siboot X (`iamgasgass/sibootX`)

- Repository: https://github.com/iamgasgass/sibootX
- License: MIT
- Baseline version used in this repository: `2.9.1` (`ashell/bin/sibootx.zip` and `nodelab/bin/sibootx.js` / `nodelab/bin/app.js`).

## BariStore (`barismd/BariStore`)

- Repository: https://github.com/barismd/BariStore
- License: MIT
- Core a-Shell/Python engine for iOS RemotePairing, Apple GSA/Developer Portal APIs, `.p12`/code-signing, TLS-PSK CDTunnel, RSD/XPC/JIT, and the Liquid Glass tab bar design.

## siboot & SideInstaller (`FrizzleM/siboot`, `FrizzleM/SideInstaller`)

- Repositories: https://github.com/FrizzleM/siboot · https://github.com/FrizzleM/SideInstaller
- `siboot` (MIT) originated the terminal bootstrapper flow; `SideInstaller` originated the on-device sideloading workflow and page design.

## iLoader X (`iamgasgass/iLoaderX`)

- Repository: https://github.com/iamgasgass/iLoaderX
- Garnet color theme, app icon design, and `Loopback.yaml` (Clash Mi mihomo loopback configuration).
- Note: This repository does **not** redistribute compiled `iLoaderX.ipa` binaries.

## Apple Public CA Certificates

The bundled packages include Apple's public Root CA and Worldwide Developer Relations (WWDR) intermediate certificates to verify and complete code-signing chains.

## Salsa modifications

Salsa is a rebranded and adapted fork of the MIT-licensed siboot X / BariStore a-Shell installer engines, with a new iOS SwiftUI app, website and theme. Original copyright notices are retained in `LICENSE`. No third-party enterprise certificate is bundled.
