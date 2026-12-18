# Tomonso Dark Mode: Dark Reader for Safari, built from source

A script that builds the open-source [Dark Reader](https://github.com/darkreader/darkreader)
extension as a Safari extension for your own Mac, signed with your own Apple developer certificate.

> **Unofficial.** Not affiliated with or endorsed by Dark Reader Ltd. If you want the official,
> supported Safari version (and to support its developers), buy
> [Dark Reader for Safari](https://apps.apple.com/app/id1438243180) on the App Store.

This repo holds no Dark Reader code and no built app. `scripts/build.sh` fetches a pinned
Dark Reader release, builds it, and wraps it with Apple's `safari-web-extension-converter`.

## Requirements

- macOS with Xcode installed (free from the App Store)
- Node.js and npm
- An "Apple Development" signing certificate in your keychain. A free Apple ID works: sign in
  under Xcode → Settings → Accounts and create the certificate there once.

## Build

```sh
cp config/local.env.example config/local.env   # then fill in your team ID and a bundle ID
scripts/build.sh --install
```

`config/local.env` is git-ignored. Your team ID is passed to `xcodebuild` on the command line,
so it is never written into a tracked file.

`--install` copies **Tomonso Dark Mode.app** to `~/Applications` and opens it. Then:

1. Safari → Settings → Extensions → tick **Tomonso Dark Mode**.
2. Click the Tomonso Dark Mode toolbar button and allow it on all websites.

If the extension doesn't appear, enable Safari → Settings → Advanced → "Show features for web
developers", then Develop → "Allow Unsigned Extensions" (this resets each time Safari quits).

To build a different Dark Reader release: `DARK_READER_VERSION=v4.9.137 scripts/build.sh`.

## Tests

```sh
tests/test-lib.sh
```

## Limits

- Mac only; no iPhone or iPad build.
- No auto-update: rerun the build with a newer `DARK_READER_VERSION`.
- Works only on Macs that trust your signing certificate, so don't share the built app.

## Licence

Build scripts: MIT (see `LICENSE`). Dark Reader: MIT, © Dark Reader Ltd (see `NOTICE`).
