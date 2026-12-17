param([Parameter(Mandatory=$true)][string]$Root, [switch]$Offline)
$ErrorActionPreference = 'Stop'
$dir = Get-Item -LiteralPath $Root
if (!$dir.PSIsContainer) { throw 'Expected installation directory' }
function Test-LocalFile([string]$Relative) {
    Test-Path -LiteralPath (Join-Path $dir.FullName $Relative) -PathType Leaf
}
$exe = Test-LocalFile 'MaaYuan.exe'
$log = Test-LocalFile 'debug\maa.log'
if (!$exe -and !$log) { throw 'No MaaYuan.exe or debug/maa.log here. Check root.' }
function Get-MaaYuanUpdate {
    $pattern = '^v?(\d+)\.(\d+)\.(\d+)(?:-beta\.?(\d+))?$'
    if (!(Test-LocalFile 'interface.json')) { return 'unknown-local' }
    $manifest = Get-Content -LiteralPath (Join-Path $dir.FullName 'interface.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $installed = [string]$manifest.version
    if ($installed -notmatch $pattern) { return 'unknown-local' }
    $current = [version]::new([int]$Matches[1],[int]$Matches[2],[int]$Matches[3],[int]$Matches[4])
    $channel = if ($installed -match '-beta') { 'beta' } else { 'stable' }
    $arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
    if ($arch -notin @('AMD64','ARM64')) { return 'unknown-arch' }
    $arch = $arch.ToLowerInvariant()
    Write-Host "Local=$installed Channel=$channel Arch=$arch"
    if ($Offline) { return 'offline' }
    $url = "https://mirrorchyan.com/api/resources/MaaYuan/latest?user_agent=maayuan-troubleshoot&channel=$channel&os=windows&arch=$arch"
    $reply = Invoke-RestMethod -Uri $url -TimeoutSec 8 -MaximumRedirection 0 -ErrorAction Stop
    $data = $reply.data
    if ([string]$reply.code -ne '0' -or $data.os -ne 'windows' -or $data.arch -ne $arch -or $data.channel -ne $channel) { return 'unavailable' }
    $latest = [string]$data.version_name
    if (($latest -match '-beta') -ne ($channel -eq 'beta')) { return 'unavailable' }
    if ($latest -notmatch $pattern) { return 'unavailable' }
    $target = [version]::new([int]$Matches[1],[int]$Matches[2],[int]$Matches[3],[int]$Matches[4])
    Write-Host "MirrorChyan=$latest"
    if ($current -lt $target) { return 'update' }
    if ($current -gt $target) { return 'ahead' }
    return 'current'
}
try { $status = Get-MaaYuanUpdate } catch { $status = 'unavailable' }
"VersionStatus=$status"
Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue | Select-Object Caption,Version,OSArchitecture | Format-List
"CPU=$([Environment]::GetEnvironmentVariable('PROCESSOR_ARCHITECTURE','Machine'))"
"Exe=$exe EmbeddedPython=$(Test-LocalFile 'python\python.exe')"
if ($exe) {
    $file = Get-Item -LiteralPath (Join-Path $dir.FullName 'MaaYuan.exe')
    "FileVersion=$($file.VersionInfo.FileVersion)"
    Get-Process -Name MaaYuan -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $file.FullName } | Select-Object Id,Responding,MainWindowHandle | Format-List
}
$base = if ($env:ProgramW6432) { $env:ProgramW6432 } else { $env:ProgramFiles }
$desktop = Join-Path $base 'dotnet\shared\Microsoft.WindowsDesktop.App'
"DesktopRuntimeStandardPath=$((Get-ChildItem -LiteralPath $desktop -Directory -ErrorAction SilentlyContinue).Name -join ',')"
$vc = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64' -ErrorAction SilentlyContinue
"VCx64InstalledField=$($vc.Installed)"
"Log=$log"
if ($log) {
    $path = Join-Path $dir.FullName 'debug\maa.log'
    "LogModified=$((Get-Item -LiteralPath $path).LastWriteTime.ToString('s'))"
    Get-Content -LiteralPath $path -Encoding UTF8 -Tail 400 |
        Select-String -Pattern 'cannot bind|adb server version|offline|unauthorized|exception|failed|error|timeout|agent|pip|copilot|resource|ocr' -AllMatches |
        ForEach-Object { $_.Matches.Value } | Group-Object | Select-Object Name,Count | Format-Table
}
