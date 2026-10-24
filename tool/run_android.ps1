param(
    [string]$AvdName = 'Pixel_7a_API_36',
    [ValidateRange(5554, 5682)]
    [int]$Port = 5554,
    [switch]$EmulatorOnly
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$androidSdk = $env:ANDROID_HOME

if (-not $androidSdk -or -not (Test-Path -LiteralPath (Join-Path $androidSdk 'emulator/emulator.exe'))) {
    $localProperties = Join-Path $projectRoot 'android/local.properties'
    if (Test-Path -LiteralPath $localProperties) {
        $sdkProperty = Get-Content -LiteralPath $localProperties |
            Where-Object { $_ -match '^sdk\.dir=' } | Select-Object -First 1
        if ($sdkProperty) {
            $androidSdk = $sdkProperty.Substring(8).Replace('\\', '\').Replace('\:', ':')
        }
    }
}

if (-not $androidSdk) {
    throw 'Android SDK tidak ditemukan. Atur ANDROID_HOME atau android/local.properties.'
}

$emulatorExe = Join-Path $androidSdk 'emulator/emulator.exe'
$adbExe = Join-Path $androidSdk 'platform-tools/adb.exe'
foreach ($executable in @($emulatorExe, $adbExe)) {
    if (-not (Test-Path -LiteralPath $executable)) {
        throw "Android SDK belum lengkap: $executable"
    }
}
if ($Port % 2 -ne 0) {
    throw 'Port emulator harus bernilai genap, misalnya 5554.'
}
if (-not $EmulatorOnly -and -not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'Flutter tidak ditemukan pada PATH.'
}

# Gunakan adb dari SDK yang sama, bukan salinan adb dari aplikasi lain.
$env:PATH = (Join-Path $androidSdk 'platform-tools') + ';' + $env:PATH
$deviceId = "emulator-$Port"
$devices = & $adbExe devices
if ($LASTEXITCODE -ne 0) { throw 'Tidak dapat membaca daftar perangkat Android.' }
$deviceLine = $devices | Where-Object { $_ -match ('^' + [regex]::Escape($deviceId) + '\s') }

if (-not $deviceLine) {
    $avds = & $emulatorExe -list-avds
    if ($LASTEXITCODE -ne 0 -or $AvdName -notin $avds) {
        throw "AVD $AvdName belum tersedia. Periksa flutter emulators atau Android Studio Device Manager."
    }
    $logDir = Join-Path $projectRoot '.dart_tool/emulator-setup'
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    $launchStamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $emulatorArgs = @('-avd', ('"' + $AvdName + '"'), '-port', $Port, '-no-boot-anim', '-netdelay', 'none', '-netspeed', 'full')
    Start-Process -FilePath $emulatorExe -ArgumentList $emulatorArgs -WindowStyle Normal `
        -RedirectStandardOutput (Join-Path $logDir "$launchStamp-stdout.log") `
        -RedirectStandardError (Join-Path $logDir "$launchStamp-stderr.log") | Out-Null
    Write-Host "Membuka $AvdName. Boot pertama dapat memerlukan beberapa menit."
}

Write-Host "Menunggu $deviceId siap..."
$bootDeadline = (Get-Date).AddMinutes(5)
$booted = $false
while ((Get-Date) -lt $bootDeadline) {
    $bootState = $null
    try {
        $bootState = & $adbExe -s $deviceId shell getprop sys.boot_completed 2>$null
    } catch {
        # ADB dapat berstatus offline selama Android masih memulai boot.
        $bootState = $null
    }
    if ($LASTEXITCODE -eq 0 -and ($bootState -join '').Trim() -eq '1') {
        $booted = $true
        break
    }
    Start-Sleep -Seconds 3
}
if (-not $booted) {
    throw 'Emulator belum selesai boot setelah 5 menit. Periksa jendela emulator dan log .dart_tool/emulator-setup.'
}

$runningAvd = & $adbExe -s $deviceId emu avd name
if ($LASTEXITCODE -ne 0 -or $AvdName -notin $runningAvd) {
    throw "Port $Port sedang dipakai AVD lain. Pilih -Port genap lain atau tutup emulator tersebut."
}
& $adbExe -s $deviceId shell input keyevent KEYCODE_WAKEUP
& $adbExe -s $deviceId shell wm dismiss-keyguard
Write-Host "Android siap: $AvdName ($deviceId)."

if ($EmulatorOnly) {
    Write-Host "Jalankan: flutter run -d $deviceId"
    return
}

Push-Location $projectRoot
try {
    & flutter run -d $deviceId
    if ($LASTEXITCODE -ne 0) { throw "flutter run gagal dengan exit code $LASTEXITCODE." }
} finally {
    Pop-Location
}
