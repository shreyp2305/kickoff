# Stack recipes

What "dev build" and "release" mean for each kind of project, and how the kit's `STACK:` slots get filled. Read the part that matches the project. Vendor facts here (free tiers, flags, features) are starting points, not verified facts: check each one the project relies on in M0 and record it in reference.md with a status. They change.

Contents: [Common to all](#common-to-all) · [Web apps](#web-apps) · [Desktop apps](#desktop-apps) · [CLI tools and libraries](#cli-tools-and-libraries)

## Common to all
- **Version and channel come from CI.** The plan job outputs `version` (X.Y.Z) and `channel` (dev | release); the package job has them as `$VERSION` and `$CHANNEL`. The build bakes both in. Nothing in the repo holds the current version number. Local builds default to dev `0.0.0`.
- **One check command** compiles, lints, and tests everything. People run it locally, `ci.yml` and `release.yml` run the same one: `npm run check`, `./gradlew check`, `uv run pytest`, `cargo test`, `go test ./...`.
- **Self-test:** run what was built the way a user gets it (installed package, packaged app, served site) and fail if it doesn't start or doesn't report `$VERSION`. This catches packaging problems that unit tests can't: missing files, missing runtime modules, wrong paths.
- **`out/`** holds exactly the files to publish. The kit adds `SHA256SUMS`. No spaces in file names: they become download names.
- **Toolchain setup with caching**, pinned to SHAs: `actions/setup-node` (`cache: npm`), `actions/setup-python` + `astral-sh/setup-uv`, `actions/setup-java` + `gradle/actions/setup-gradle`, `dtolnay/rust-toolchain` + `Swatinem/rust-cache`, `actions/setup-go`, `actions/setup-dotnet`.
- **Secrets** live in GitHub secrets, reach steps only through `env:`, are checked early in plan (only when publishing), and never end up in build output (D-005).

## Web apps
**Dev build** = the branch deployed to a preview URL; without a host that has previews, a downloadable build only. **Release** = the production deploy of `main`.

Hosts (check current free tiers and limits in M0):
| Host | Fits | Notes |
|---|---|---|
| Cloudflare Pages / Workers | static sites, SPAs, small APIs (Workers) | deploy from Actions with Wrangler and an API-token secret; a branch name gives a preview URL |
| Vercel / Netlify | framework sites (Next.js, …) | their Git integration deploys every push by itself. To keep CI in charge of releases, turn that off and deploy with their CLI and a token. |
| GitHub Pages | static sites | free for public repos; private repos likely need a paid plan (reference.md). One site per repo, no previews. |
| Fly.io / Render / Railway | apps with a server or a database | check what's free today; databases usually cost |

Slots:
- **Check:** e.g. `npm ci && npm run check` (lint, type-check, unit tests).
- **Build:** inject the version at build time (Vite: `VITE_APP_VERSION=$VERSION VITE_APP_CHANNEL=$CHANNEL npm run build`). Show it in the footer or an About page, and write `version.json` (`{"version": "…", "channel": "…"}`) into the output. Zip the built site into `out/<app>-$VERSION.zip` for the GitHub release.
- **Self-test:** serve the built output locally (`python3 -m http.server -d dist 8080 &`), then request the start page and `version.json` and compare the version. For more, a Playwright smoke test.
- **Publish:** dev → preview deploy, release → production deploy, after the GitHub release step. Put the URL into the step summary. Needs the host's token as a secret.
- **M0 "Done when":** the preview URL shows "<App> Dev 0.0.1"; after the merge, production shows 0.1.0.
- **With a backend or database:** migrations run in the deploy step before the new code goes live, and dev builds never touch the production database (separate preview environment or none).

## Desktop apps
**Dev build** = a separately named app ("<App> Dev": its own app ID, data folder, and installer identity) published as a GitHub pre-release. It installs **side by side** with the release and never upgrades it, so a dev build can't break the copy that's used every day. **Release** = the normal app.

Stacks (decide in the kickoff):
| Stack | Installers | Notes |
|---|---|---|
| Compose Multiplatform Desktop (Kotlin) | MSI, DMG, DEB through jpackage (`packageMsi` …) | needs a JDK in CI; bundles a trimmed Java runtime whose module list must be complete (the self-test catches gaps); MSI version limit |
| Tauri (Rust + web UI) | MSI (WiX) or NSIS `.exe`, DMG, AppImage/DEB | small installers using the OS webview; needs Rust and Node in CI |
| Electron | NSIS/MSI via electron-builder, DMG, AppImage | large installers, mature tooling |
| .NET (WPF / WinUI / Avalonia) | MSIX, MSI, or a zip | Windows-centric; Avalonia is cross-platform |

Slots and specifics:
- **Package runner:** the target OS (`windows-latest` for Windows installers, `macos-latest` for DMG). Tests stay on Linux in the plan job (D-004).
- **Identity:** dev and release get different names, app IDs / bundle identifiers, data folders, and (MSI) **upgrade codes**. Generate both upgrade codes once, record them in a decision, and never change them: a changed code installs a second copy instead of upgrading.
- **MSI versions** must be numeric, at most 255.255.65535: set the default `VERSION_MAX` in `version.sh` to `255.255.65535`. This is also why the kit's versions have no suffixes.
- **Per-user install** where the installer allows it: no admin prompt, so updates need no elevation.
- **Self-test:** a `--self-test` flag that starts the packaged app without a window, does one real thing (e.g. an HTTPS request to the version file), writes a report file, and exits. Windows GUI launchers may not pass console output or exit codes back, so the workflow reads the report file.
- **Updates from a private repo:** installed apps can't see private releases without a token, and a token inside an installer can be extracted. The proven pattern: a tiny **public** repo holding only `manifest.json` (version, date, and release URL per channel), written by CI through a **deploy key** that can write to that one repo, using `tools/release/update-manifest.sh` (never moves an entry backwards, keeps unknown fields). The app shows "New version available" and opens the release page; it only opens URLs under the project's own releases page. A public code repo can use GitHub's latest-release API instead.
- **Unsigned builds:** Windows SmartScreen asks once ("More info → Run anyway"); Smart App Control blocks unsigned apps outright, so it must be off on PCs that run them. macOS Gatekeeper needs right-click → Open, or notarization (paid Apple developer account). Code signing goes to the backlog until other people install the app.
- **Developing in WSL for Windows** (profile: no dev tools on Windows): two loops. Everyday work runs the Linux build through WSLg. Windows-specific checks use a portable Windows copy assembled in WSL (app files plus a Windows runtime downloaded with a pinned checksum), copied to `%LOCALAPPDATA%\<App>-DevRun\` and started through WSL interop: about 10 seconds per try, nothing installed. The CI installer stays the acceptance test.

## CLI tools and libraries
**Dev build** = a GitHub pre-release with the built artifacts (binaries, wheels, tarballs). **Release** = the GitHub release plus a registry publish. Registries only get releases, so their version list skips the dev numbers (0.1.0, 0.1.4, 0.2.0); that's harmless and simpler than separate pre-release numbering.

| Ecosystem | Build into `out/` | Publish a release | Version injection (before the build) |
|---|---|---|---|
| npm (Node/TS) | `npm pack --pack-destination out` | `npm publish`, ideally with trusted publishing (OIDC, no token; check current setup) | `npm version "$VERSION" --no-git-tag-version` |
| PyPI (Python) | `uv build --out-dir out` | trusted publishing (OIDC) with `pypa/gh-action-pypi-publish`, no token | write `$VERSION` into `pyproject.toml` (`uv version "$VERSION"` if the installed uv has it, otherwise sed) |
| crates.io (Rust) | `cargo build --release` per target, archives | `cargo publish` (token, or trusted publishing if available; check) | set `version` in `Cargo.toml` (`cargo set-version` from cargo-edit, or sed) |
| Go | `go build -ldflags "-X main.version=$VERSION"` per OS/arch, archives (or GoReleaser) | the tag is the release for `go install`; binaries on the GitHub release | `-ldflags` |
| Standalone binaries | a matrix over OS/arch, one archive each | GitHub release; optional Homebrew tap or Scoop bucket | per language |

Specifics:
- `--version` prints `X.Y.Z` (plus `(dev)` for dev builds).
- **Self-test:** install the artifact into a clean environment (a fresh venv; `npm install ./out/*.tgz` in a temp folder; the binary on a clean runner), then run `--version` and one real command.
- **Trusted publishing (OIDC)** needs `id-token: write` on the publish job and a one-time setup on the registry's website. Prefer it to long-lived tokens.
- **Multi-OS binaries:** the package job becomes a matrix; each leg uploads its own artifact name (`build-${{ matrix.os }}`), and publish downloads them all (`pattern: build-*`, `merge-multiple: true`). The checksum step then runs in publish, over the merged `out/`.
- **Libraries:** before 1.0, breaking changes go out as minor bumps (the kit's default: `feat` → minor; major only through `Release: major`). Say so in the README once the library is public.
