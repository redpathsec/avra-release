# AVRA releases

Public binary releases for AVRA.

This repository is populated by the release workflow in `redpathsec/avra`.
Each GitHub release contains prebuilt AVRA binaries plus SHA-256 checksums.

## Install

### Linux and macOS

```sh
curl -fsSL https://raw.githubusercontent.com/redpathsec/avra-release/main/scripts/install.sh | bash
```

Install a specific version:

```sh
curl -fsSL https://raw.githubusercontent.com/redpathsec/avra-release/main/scripts/install.sh | bash -s -- --version v0.2.0
```

Install somewhere other than `~/.avra`:

```sh
curl -fsSL https://raw.githubusercontent.com/redpathsec/avra-release/main/scripts/install.sh | bash -s -- --prefix /usr/local
```

### Windows

Run in PowerShell:

```powershell
irm https://raw.githubusercontent.com/redpathsec/avra-release/main/scripts/install.ps1 | iex
```

Install a specific version:

```powershell
$env:AVRA_VERSION = "v0.2.0"; irm https://raw.githubusercontent.com/redpathsec/avra-release/main/scripts/install.ps1 | iex
```

Install somewhere other than `%LOCALAPPDATA%\avra`:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/redpathsec/avra-release/main/scripts/install.ps1))) -Prefix "C:\Tools\avra"
```

## Verify

Restart your shell, then run:

```sh
avra --version
```

The installers add these binaries to your user PATH:

- `avra`
- `avra-guest-agent`
- `avra-mcp`
- `avra-worker`

## Supported builds

- Linux x86_64: `x86_64-unknown-linux-musl`
- macOS universal: `universal-apple-darwin`
- Windows x86_64: `x86_64-pc-windows-msvc`
