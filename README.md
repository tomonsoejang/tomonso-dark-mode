# Tomonso Dark Mode

A Safari extension for macOS that gives every website a dark theme.

## Repository layout

| Path | What it is |
|---|---|
| `extension/` | The web extension source (TypeScript). Built with its own `npm` scripts. |
| `scripts/build.sh` | Builds the extension, wraps it in a macOS app with Apple's `safari-web-extension-converter`, and signs it. |
| `scripts/generate-icons.swift` | Draws the app and toolbar icons. |
| `tests/test-lib.sh` | Tests for the build helpers. |
| `site/` | The website, darkmode.tomonso.com: static files in `site/public`, served by a Cloudflare Worker (`site/wrangler.jsonc`). |
| `tests/test-site.sh` | Checks the website: no broken links, and every page the extension links to exists. |

## Requirements

- macOS with Xcode
- Node.js and npm
- An "Apple Development" signing certificate in your keychain (Xcode → Settings → Accounts)

## Build

```sh
cp config/local.env.example config/local.env   # then fill in your team ID and a bundle ID
scripts/build.sh --install
```

`config/local.env` is git-ignored; the team ID is passed to `xcodebuild` on the command line and
is never written into a tracked file. The build stops if upstream branding shows up in the
built extension (see `find_brand_leaks` in `scripts/lib.sh`).

`--install` copies **Tomonso Dark Mode.app** to `~/Applications` and opens it. Then in Safari:
Settings → Extensions → tick **Tomonso Dark Mode**, and allow it on all websites.

## Tests

```sh
tests/test-lib.sh                       # build helpers
tests/test-site.sh                      # website
(cd extension && npm test && npm run lint)  # extension
```

## Website

`site/public` holds plain HTML and CSS; there is no build step. To preview it locally:

```sh
cd site && npx wrangler dev
```

It deploys automatically: Cloudflare Workers Builds is connected to this repository and runs
`npx wrangler deploy` in `site/` on every push to `main`. The Worker name in the Cloudflare dashboard
must match `name` in `site/wrangler.jsonc` (`tomonso-dark-mode-site`).

## Updating the extension engine

`extension/` was added with a subtree merge from the `upstream-darkreader` branch, which holds the
unmodified upstream source. To take a newer upstream release, commit its source as a new commit on
`upstream-darkreader`, then run `git merge -X subtree=extension upstream-darkreader`.

## Licence

See `LICENSE` and `NOTICE`. `extension/` includes third-party code under the MIT licence
(`extension/LICENSE`); its notice ships inside the app as `ui/assets/licenses.txt`.
