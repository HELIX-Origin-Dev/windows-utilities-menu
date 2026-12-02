## Summary

<!-- Briefly describe what this PR changes and why. -->

## Related Issues

<!-- e.g., Closes #123 -->

## Type of Change

- [ ] Bug fix (non-breaking change that fixes an issue)
- [ ] New native utility or module (`scripts\catalog.ps1` + `scripts\*.bat`)
- [ ] External tool / Sysinternals integration enhancement
- [ ] Registry / Desktop context menu improvement (`registry\*.reg`)
- [ ] Refactor / internal cleanup
- [ ] Documentation update (`README.md`, `README.txt`, `docs\`)

## Verification Checklist

- [ ] All `.ps1` files under `scripts\` pass `[System.Management.Automation.Language.Parser]::ParseFile` with 0 syntax errors
- [ ] Tested on **PowerShell 7.x (`pwsh`)** on Windows 11
- [ ] `scripts\catalog.ps1`, `registry\*.reg`, and CLI flags (`--help`, `--list`, `--run`, `--sysinternals`) are in sync
- [ ] `.bat`, `.reg`, `.ps1`, and `.txt` files use Windows CRLF line endings
- [ ] Updated `README.txt` if runtime user-facing behavior changed (for release ZIP packaging)
- [ ] Updated `CHANGELOG.md` under `[Unreleased]`

## Test Notes

<!-- Summarize how you verified the change. -->
