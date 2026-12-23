# Contributing

Please open an issue in [Hezric/Earmuff](https://github.com/Hezric/Earmuff) before a substantial change. Specifications use parent issues; implementation uses native sub-issues. The labels `ready-for-agent`, `in-progress`, `blocked`, and `done` record delivery state.

Use a `<type>/<short-desc>` branch and signed, scoped Conventional Commits, such as `fix(audio): handle a disconnected endpoint`. Public contributions are English; keep the Chinese README synchronized. [AGENTS.md](AGENTS.md) describes the repository workflow.

Run the checks in [CI](.github/workflows/ci.yml). Keep audio tests simulated. Launching Earmuff immediately enables protection and can lower the real default output's volume; get the user's authorization before a hardware check. `vp run dev` previews only the frontend and is safe.

On Windows 11, install stable MSVC Rust, Visual Studio C++ Build Tools, Node.js LTS, WebView2 and Vite+. Run `vp install --frozen-lockfile`, then `vp run build:app`. The executable is `src-tauri/target/release/earmuff.exe`. Build verification reads file metadata without launching; launching can change real audio. `vp run dev` is the simulated frontend preview.

Open one PR per coherent change with the behavior and test results. Required jobs are `test` and `policy`. Main requires signed, tested, linear history. Rebase stale branches locally and re-sign, then use `--force-with-lease` only on your branch. Maintainers squash-merge using the PR title and body and verify the resulting signature. Weekly grouped Dependabot updates use the same checks and squash policy.

Contributions are licensed under MIT. Report security issues privately through the repository Security tab when available.

Use `vp run test:rust` for Rust tests. Both native entries use the [project build cache](docs/features/build-cache.md); run `pwsh -NoProfile -File scripts/test-build-cache.ps1` to verify its cleanup.

## Release

Release only on explicit user instruction. Ship an immediate change with its version bump and changelog in the same PR under a descriptive scoped Conventional Commit title. A release without an accompanying change uses a separate `chore(release): prepare the release` PR containing only version bumps, changelog updates and lockfile version fields. Preserve merged history and never move an existing tag. Use git-cliff with `cliff.toml` and update the version fields in `package.json`, `package-lock.json`, `src-tauri/Cargo.toml`, `src-tauri/Cargo.lock`, and `src-tauri/tauri.conf.json` together. After the tested squash merge, verify its signature and create a signed annotated immutable `vX.Y.Z` tag. The release workflow validates the source, builds portable archives with dependency notices, and publishes changelog notes and SHA256. Verify the downloaded artifacts and signatures before reporting a release.
