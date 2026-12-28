param(
    [string]$GodotExe = "$env:LOCALAPPDATA\Temp\opencode\godot\Godot_v4.4-stable_win64_console.exe",
    [string]$Adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe",
    [switch]$Install
)

$ErrorActionPreference = "Stop"
$proj = Split-Path -Parent $PSScriptRoot
$buildDir = Join-Path $proj "build"
New-Item -ItemType Directory -Force -Path $buildDir | Out-Null

if (-not (Test-Path $GodotExe)) { throw "Godot executable not found: $GodotExe" }
$apk = Join-Path $buildDir "ashes-crown-debug.apk"
if (Test-Path $apk) { Remove-Item $apk -Force }

Write-Host "==> Export debug APK: $apk"
& $GodotExe --headless --path $proj --export-debug "Android" $apk
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $apk)) { throw "Export failed (exit code $LASTEXITCODE)" }

$file = Get-Item $apk
Write-Host ("APK: {0} ({1:N2} MB) SHA256 {2}" -f $file.FullName, ($file.Length / 1MB), (Get-FileHash $apk -Algorithm SHA256).Hash)

if ($Install) {
    if (-not (Test-Path $Adb)) { throw "adb not found: $Adb" }
    & $Adb install -r $apk
    if ($LASTEXITCODE -ne 0) { throw "adb install failed (exit code $LASTEXITCODE)" }
    & $Adb shell am start -W -n com.embercrown.prototype/com.godot.game.GodotApp
}
