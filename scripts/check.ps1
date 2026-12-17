param([Parameter(Mandatory=$true)][string]$Root)
$ErrorActionPreference = 'Stop'
$dir = Get-Item -LiteralPath $Root
if (!$dir.PSIsContainer) { throw 'Expected installation directory' }
function Test-LocalFile([string]$Relative) {
    Test-Path -LiteralPath (Join-Path $dir.FullName $Relative) -PathType Leaf
}
$exe = Test-LocalFile 'MaaYuan.exe'
$log = Test-LocalFile 'debug\maa.log'
if (!$exe -and !$log) { throw 'No MaaYuan.exe or debug/maa.log here. Check root.' }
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
