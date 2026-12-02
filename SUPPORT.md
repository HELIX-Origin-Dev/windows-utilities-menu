# Support

## Where to ask

| Need | Use |
|---|---|
| Reproducible defect | Bug report issue form |
| Proposed utility, external suite, or enhancement | Feature request issue form |
| Usage question | Discussions or a clearly titled issue after checking the docs |
| Security vulnerability | Follow [SECURITY.md](SECURITY.md); do not open a public issue |

## Before opening an issue

Read:

- [Getting Started](docs/user/getting-started.md)
- [CLI Reference](docs/user/cli-reference.md)
- [Desktop Context Menu & Sysinternals](docs/user/context-menu.md)
- [Troubleshooting](docs/user/troubleshooting.md)

## Information to include

For the fastest help, include:

- your PowerShell 7 version (`$PSVersionTable.PSVersion`) and Windows 11 build (`winver` or `(Get-CimInstance Win32_OperatingSystem).BuildNumber`);
- the exact command (`WindowsUtilitiesMenu.bat --run ...`) or Desktop context menu entry you clicked;
- whether the optional Sysinternals Suite submenu or Windows 11 classic context menu toggle is enabled;
- expected versus actual behavior;
- any console output or DISM/SFC exit codes (with personal usernames or private local paths removed).

Never include secret values, auth tokens, credentials, or passwords.
