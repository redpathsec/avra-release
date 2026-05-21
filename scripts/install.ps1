# AVRA installer (Windows)
#
# One-liner (PowerShell):
#   irm https://raw.githubusercontent.com/redpathsec/avra-release/main/scripts/install.ps1 | iex
#
# Pin a version:
#   $env:AVRA_VERSION="v0.2.0"; irm https://raw.githubusercontent.com/redpathsec/avra-release/main/scripts/install.ps1 | iex

param(
    [string]$Version = $env:AVRA_VERSION,
    [string]$Prefix = "$env:LOCALAPPDATA\avra"
)

$repo = "redpathsec/avra-release"
$target = "x86_64-pc-windows-msvc"

if (-not $Version) {
    $Version = "latest"
}

if ($Version -eq "latest") {
    try {
        $latest = Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases/latest"
        $Version = $latest.tag_name
    } catch {
        Write-Error "Could not resolve latest AVRA release: $_"
        exit 1
    }
}

$asset = "avra-${Version}-${target}.zip"
$releaseUrl = "https://github.com/$repo/releases/download/$Version/$asset"
$checksumUrl = "$releaseUrl.sha256"

$tmpDir = Join-Path $env:TEMP "avra-install-$([System.Guid]::NewGuid().ToString('N').Substring(0,8))"
New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null

try {
    Write-Host "Downloading avra $Version for Windows..."
    $zipPath = Join-Path $tmpDir $asset
    Invoke-WebRequest -Uri $releaseUrl -OutFile $zipPath

    # Verify checksum (best-effort)
    try {
        $checksumPath = Join-Path $tmpDir "$asset.sha256"
        Invoke-WebRequest -Uri $checksumUrl -OutFile $checksumPath
        Write-Host "Verifying checksum..."
        $expected = (Get-Content $checksumPath).Split(' ')[0].Trim()
        $actual = (Get-FileHash $zipPath -Algorithm SHA256).Hash
        if ($expected -ne $actual) {
            Write-Error "Checksum mismatch! Expected: $expected, got: $actual"
            exit 1
        }
    } catch {
        Write-Host "Warning: Could not verify checksum (continuing)."
    }

    Write-Host "Extracting..."
    Expand-Archive -Path $zipPath -DestinationPath $tmpDir -Force

    # Install
    $binDir = Join-Path $Prefix "bin"
    New-Item -ItemType Directory -Force -Path $binDir | Out-Null

    $binaries = @("avra.exe", "avra-guest-agent.exe", "avra-mcp.exe", "avra-worker.exe")
    foreach ($bin in $binaries) {
        $src = Join-Path $tmpDir $bin
        if (Test-Path $src) {
            Copy-Item -Path $src -Destination $binDir -Force
        }
    }

    # Add to PATH (user-level)
    $currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($currentPath -notlike "*$binDir*") {
        [Environment]::SetEnvironmentVariable("Path", "$currentPath;$binDir", "User")
        Write-Host "Added $binDir to user PATH"
    }

    Write-Host ""
    Write-Host "AVRA installed to $binDir"
    Write-Host "Run 'avra --version' to verify."
    Write-Host "Restart your terminal or run: `$env:Path += ';$binDir'"

} finally {
    Remove-Item -Recurse -Force $tmpDir -ErrorAction SilentlyContinue
}
