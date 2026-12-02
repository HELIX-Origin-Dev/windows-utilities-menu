# Release Packaging

Standalone release archives are built automatically by `.github\workflows\release.yml` when a semantic version tag (`v*.*.*`) is pushed, or via manual `workflow_dispatch` (which defaults to `dry_run: true`).

## Strict Runtime Allowlist

Release archives (`windows-utilities-menu-<tag>.zip`) ship **only** runtime files plus the plain-text release guide (`README.txt`):

- `README.txt`
- `WindowsUtilitiesMenu.bat`
- `Install.bat`
- `Uninstall.bat`
- `registry\` (core and optional `.reg` templates)
- `scripts\` (PowerShell 7 and Batch scripts)

Repository-only files (`.md`, `docs\`, `.github\`, `book\`, `plan.txt`, `LICENSE`, `book.toml`) are strictly audited and excluded from the ZIP archive.

## Artifacts Produced

- `windows-utilities-menu-<tag>.zip`
- `windows-utilities-menu-<tag>.zip.sha256`
- Generated release notes sourced from `CHANGELOG.md`
