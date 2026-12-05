$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

function Fail([string]$message) {
    throw "UULink install failed: $message"
}

$setupUrl = if ($env:UULINK_SETUP_URL) { $env:UULINK_SETUP_URL } else { 'https://nohup-web.oss-cn-beijing.aliyuncs.com/download/windows/UULink-Setup-latest.exe' }

if ([Environment]::OSVersion.Platform -ne 'Win32NT') { Fail 'This script is for Windows only. On a Mac run: curl -fsSL https://uulink.pro/install.sh | sh' }
if (-not [Environment]::Is64BitOperatingSystem) { Fail 'UULink requires 64-bit Windows.' }
if ([Environment]::OSVersion.Version.Build -lt 17763) { Fail "UULink requires Windows 10 (1809) or later. This PC is build $([Environment]::OSVersion.Version.Build)." }

[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$work = Join-Path $env:TEMP ("uulink-install-" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
$setup = Join-Path $work 'UULink-Setup.exe'

try {
    Write-Host 'Downloading UULink...'
    if (Test-Path -LiteralPath $setupUrl) {
        Copy-Item -LiteralPath $setupUrl -Destination $setup
    } else {
        try { Invoke-WebRequest -Uri $setupUrl -OutFile $setup -UseBasicParsing }
        catch { Fail "Download failed ($($_.Exception.Message)). Check the network and try again." }
    }

    Write-Host 'Installing UULink for the current user...'
    $arguments = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /NOLAUNCH /TASKS=autostart'
    $process = Start-Process -FilePath $setup -ArgumentList $arguments -PassThru -Wait
    if ($process.ExitCode -ne 0) { Fail "The installer exited with code $($process.ExitCode)." }

    $app = Join-Path $env:LOCALAPPDATA 'Programs\UULink\UULink.exe'
    if (-not (Test-Path -LiteralPath $app)) { Fail "UULink.exe was not found at $app after installing." }
    $version = (Get-Item -LiteralPath $app).VersionInfo.ProductVersion
    Write-Host "UULink $version installed."

    if (-not $env:UULINK_NO_OPEN) {
        Start-Process -FilePath $app -ArgumentList '--pair'
        Write-Host 'UULink is running in the taskbar notification area (it may be under the "^" arrow) and shows a pairing QR code. Scan it with the UULink app on the iPhone.'
    }
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}
