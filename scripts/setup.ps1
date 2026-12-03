param(
    [string]$Target = ""
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Set-Location $RepoRoot

function Refresh-SessionPath {
    $machine = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $user = [Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$machine;$user"
}

function Add-ToUserPath([string]$Dir) {
    if (-not (Test-Path $Dir)) { return }
    $current = [Environment]::GetEnvironmentVariable("Path", "User")
    if (-not $current) { $current = "" }
    $parts = $current.Split(";", [System.StringSplitOptions]::RemoveEmptyEntries)
    if ($parts -notcontains $Dir) {
        $newPath = if ($current) { "$current;$Dir" } else { $Dir }
        [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
    }
    if (($env:Path.Split(";")) -notcontains $Dir) {
        $env:Path = "$Dir;$env:Path"
    }
}

function Ensure-Git {
    if (Get-Command git -ErrorAction SilentlyContinue) {
        Write-Host "[OK] Git found." -ForegroundColor Green
        return
    }
    Write-Host "[*] Git not found. Installing via winget..." -ForegroundColor Yellow
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        winget install --id Git.Git -e --accept-package-agreements --accept-source-agreements
        Refresh-SessionPath
    }
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        throw "Git is required. Please install from https://git-scm.com/download/win and re-run setup.bat."
    }
}

function Ensure-Flutter {
    foreach ($candidate in @("C:\flutter\bin", "C:\dev\flutter\bin", "$env:LOCALAPPDATA\flutter\bin")) {
        if (Test-Path (Join-Path $candidate "flutter.bat")) {
            Add-ToUserPath $candidate
            break
        }
    }
    if (Get-Command flutter -ErrorAction SilentlyContinue) {
        Write-Host "[OK] Flutter found: $((Get-Command flutter).Source)" -ForegroundColor Green
        return
    }

    Write-Host "[*] Flutter SDK not found. Installing automatically..." -ForegroundColor Yellow
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        try {
            winget install --id Google.Flutter -e --accept-package-agreements --accept-source-agreements
            Refresh-SessionPath
        } catch {
            Write-Host "[!] winget Flutter install did not complete; downloading official stable SDK..." -ForegroundColor Yellow
        }
    }

    if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
        $releasesJson = Invoke-RestMethod -Uri "https://storage.googleapis.com/flutter_infra_release/releases/releases_windows.json"
        $stableHash = $releasesJson.current_release.stable
        $release = $releasesJson.releases | Where-Object { $_.hash -eq $stableHash } | Select-Object -First 1
        if (-not $release) { throw "Could not resolve latest Flutter stable release URL." }
        $zipUrl = "$($releasesJson.base_url)/$($release.archive)"
        $zipPath = Join-Path $env:TEMP "flutter_stable_sdk.zip"
        $installParent = "C:\"
        if (-not (Test-Path $installParent)) { $installParent = $env:LOCALAPPDATA }
        Write-Host "    Downloading $zipUrl ..."
        Invoke-WebRequest -Uri $zipUrl -OutFile $zipPath
        Write-Host "    Extracting Flutter SDK to $installParent ..."
        Expand-Archive -Path $zipPath -DestinationPath $installParent -Force
        Remove-Item $zipPath -Force -ErrorAction SilentlyContinue
        $binDir = Join-Path $installParent "flutter\bin"
        Add-ToUserPath $binDir
    }

    if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
        throw "Flutter installation failed. Add flutter\bin to PATH and re-run setup.bat."
    }
    Write-Host "[OK] Flutter installed successfully!" -ForegroundColor Green
}

function Ensure-Jdk17 {
    if (Get-Command java -ErrorAction SilentlyContinue) {
        Write-Host "[OK] Java found: $((Get-Command java).Source)" -ForegroundColor Green
        return
    }
    Write-Host "[*] JDK 17 not found (needed for Android Gradle & sdkmanager). Installing Temurin 17..." -ForegroundColor Yellow
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        winget install --id EclipseAdoptium.Temurin.17.JDK -e --accept-package-agreements --accept-source-agreements
        Refresh-SessionPath
    }
    if (-not (Get-Command java -ErrorAction SilentlyContinue)) {
        throw "JDK 17 installation failed. Install Eclipse Temurin 17 and re-run setup.bat."
    }
    Write-Host "[OK] JDK 17 installed." -ForegroundColor Green
}

function Find-AndroidSdk {
    $candidates = @(
        $env:ANDROID_HOME,
        $env:ANDROID_SDK_ROOT,
        (Join-Path $env:LOCALAPPDATA "Android\Sdk")
    ) | Where-Object { $_ -and (Test-Path $_) }
    return ($candidates | Select-Object -First 1)
}

function Ensure-AndroidSdk([switch]$NeedEmulator) {
    Ensure-Jdk17
    $sdk = Find-AndroidSdk
    if (-not $sdk) {
        $sdk = Join-Path $env:LOCALAPPDATA "Android\Sdk"
        New-Item -ItemType Directory -Path $sdk -Force | Out-Null
    }

    $sdkManager = Join-Path $sdk "cmdline-tools\latest\bin\sdkmanager.bat"
    if (-not (Test-Path $sdkManager)) {
        Write-Host "[*] Android SDK Command-Line Tools not found. Downloading from Google..." -ForegroundColor Yellow
        $repoXml = (Invoke-WebRequest -Uri "https://dl.google.com/android/repository/repository2-3.xml" -UseBasicParsing).Content
        $matches = [regex]::Matches($repoXml, "commandlinetools-win-\d+_latest\.zip")
        $zipName = if ($matches.Count -gt 0) { ($matches | ForEach-Object { $_.Value } | Sort-Object -Unique | Select-Object -Last 1) } else { "commandlinetools-win-9862592_latest.zip" }
        $url = "https://dl.google.com/android/repository/$zipName"
        $zipPath = Join-Path $env:TEMP $zipName
        $tmpExtract = Join-Path $env:TEMP "android_cmdline_extract"
        if (Test-Path $tmpExtract) { Remove-Item $tmpExtract -Recurse -Force }
        Write-Host "    Downloading $url ..."
        Invoke-WebRequest -Uri $url -OutFile $zipPath
        Expand-Archive -Path $zipPath -DestinationPath $tmpExtract -Force
        Remove-Item $zipPath -Force -ErrorAction SilentlyContinue

        $latestDir = Join-Path $sdk "cmdline-tools\latest"
        New-Item -ItemType Directory -Path (Split-Path $latestDir) -Force | Out-Null
        if (Test-Path $latestDir) { Remove-Item $latestDir -Recurse -Force }
        Move-Item -Path (Join-Path $tmpExtract "cmdline-tools") -Destination $latestDir
        Remove-Item $tmpExtract -Recurse -Force -ErrorAction SilentlyContinue
    }

    $env:ANDROID_HOME = $sdk
    $env:ANDROID_SDK_ROOT = $sdk
    [Environment]::SetEnvironmentVariable("ANDROID_HOME", $sdk, "User")
    Add-ToUserPath (Join-Path $sdk "platform-tools")
    Add-ToUserPath (Join-Path $sdk "emulator")
    Add-ToUserPath (Join-Path $sdk "cmdline-tools\latest\bin")

    $localProps = Join-Path $RepoRoot "android\local.properties"
    "sdk.dir=$($sdk.Replace('\', '\\'))" | Set-Content -Path $localProps -Encoding ASCII

    if (-not (Test-Path (Join-Path $sdk "platform-tools\adb.exe")) -or -not (Test-Path (Join-Path $sdk "platforms\android-35"))) {
        Write-Host "[*] Installing Android SDK platform-tools, Android 35 platform & build-tools..." -ForegroundColor Cyan
        $yes = ("y`n" * 20)
        $yes | & $sdkManager "--sdk_root=$sdk" --licenses | Out-Null
        & $sdkManager "--sdk_root=$sdk" "platform-tools" "platforms;android-35" "build-tools;35.0.0"
    }

    if ($NeedEmulator) {
        $emuExe = Join-Path $sdk "emulator\emulator.exe"
        $avdManager = Join-Path $sdk "cmdline-tools\latest\bin\avdmanager.bat"
        if (-not (Test-Path $emuExe)) {
            Write-Host "[*] Installing Android Emulator & Android 14 (API 34) system image..." -ForegroundColor Cyan
            $yes = ("y`n" * 20)
            $yes | & $sdkManager "--sdk_root=$sdk" --licenses | Out-Null
            & $sdkManager "--sdk_root=$sdk" "emulator" "system-images;android-34;google_apis;x86_64"
        }
        $avds = & $emuExe -list-avds 2>$null
        if (-not $avds) {
            if (-not (Test-Path (Join-Path $sdk "system-images\android-34\google_apis\x86_64"))) {
                & $sdkManager "--sdk_root=$sdk" "system-images;android-34;google_apis;x86_64"
            }
            Write-Host "[*] Creating Android Virtual Device 'CropSight_Pixel'..." -ForegroundColor Cyan
            "no" | & $avdManager create avd -n "CropSight_Pixel" -k "system-images;android-34;google_apis;x86_64" --force
        }
    }

    & flutter config --android-sdk "$sdk" | Out-Null
    Write-Host "[OK] Android SDK ready at $sdk" -ForegroundColor Green
    return $sdk
}

function Ensure-WindowsCppToolchain {
    $vsWhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    if (Test-Path $vsWhere) {
        $hasVc = & $vsWhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath 2>$null
        if ($hasVc) {
            Write-Host "[OK] Visual Studio C++ Desktop toolchain found." -ForegroundColor Green
            return
        }
    }
    Write-Host "[*] Installing Visual Studio 2022 C++ Build Tools (required for Windows desktop build)..." -ForegroundColor Yellow
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        winget install --id Microsoft.VisualStudio.2022.BuildTools -e --accept-package-agreements --accept-source-agreements --override "--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
    }
}

function Configure-ExistingAndroidSdk {
    $sdk = Find-AndroidSdk
    $localProps = Join-Path $RepoRoot "android\local.properties"
    if ($sdk) {
        "sdk.dir=$($sdk.Replace('\', '\\'))" | Set-Content -Path $localProps -Encoding ASCII
        Write-Host "[OK] Android SDK configured: $sdk" -ForegroundColor Green
    } else {
        if (Test-Path $localProps) { Remove-Item $localProps -Force }
        Write-Host "[i] Android SDK not found yet (will auto-install if you choose Android / APK)." -ForegroundColor DarkGray
    }
}

function Get-DartDefines {
    $defines = @()
    $envFile = Join-Path $RepoRoot ".env"
    if (Test-Path $envFile) {
        foreach ($line in Get-Content $envFile) {
            $t = $line.Trim()
            if (-not $t -or $t.StartsWith("#") -or -not $t.Contains("=")) { continue }
            $parts = $t.Split("=", 2)
            $k = $parts[0].Trim()
            $v = $parts[1].Trim()
            if ($v -and $k -in @("OPENWEATHER_API_KEY", "GROQ_API_KEY")) {
                $defines += "--dart-define=$k=$v"
            }
        }
    }
    return $defines
}

function Launch-WebRelease {
    $defines = Get-DartDefines
    Write-Host "`n[*] Building release Web bundle (with Edge-AI WASM)..." -ForegroundColor Cyan
    & flutter build web --release @defines
    if ($LASTEXITCODE -ne 0) { throw "Web build failed." }

    $url = "http://127.0.0.1:8765/"
    Write-Host "[*] Opening $url in your default browser..." -ForegroundColor Green
    Start-Process $url
    & dart run tool/serve_web.dart --port=8765
}

function Launch-Android {
    $defines = Get-DartDefines
    $sdk = Ensure-AndroidSdk -NeedEmulator
    $adb = Join-Path $sdk "platform-tools\adb.exe"
    $emu = Join-Path $sdk "emulator\emulator.exe"

    $devs = & $adb devices 2>$null | Select-String "\bdevice$"
    if (-not $devs) {
        $avd = & $emu -list-avds 2>$null | Select-Object -First 1
        if ($avd) {
            Write-Host "[*] Booting Android Emulator ($avd)..." -ForegroundColor Cyan
            Start-Process $emu -ArgumentList "-avd", $avd
            & $adb wait-for-device
            do {
                Start-Sleep -Seconds 2
                $booted = (& $adb shell getprop sys.boot_completed 2>$null)
            } while ($booted -ne "1")
            Write-Host "[OK] Emulator booted." -ForegroundColor Green
        }
    }
    & flutter run @defines
}

function Setup-OptionalSubprojects {
    if ((Get-Command npm -ErrorAction SilentlyContinue) -and (Test-Path "backend\package.json")) {
        Write-Host "[*] Installing backend Node.js dependencies..." -ForegroundColor Cyan
        Push-Location backend
        npm install
        Pop-Location
    } else {
        Write-Host "[i] Skipping backend npm install (Node.js not found)." -ForegroundColor DarkGray
    }

    if ((Get-Command python -ErrorAction SilentlyContinue) -and (Test-Path "ml\requirements.txt")) {
        Write-Host "[*] Setting up Python venv in ml\.venv..." -ForegroundColor Cyan
        if (-not (Test-Path "ml\.venv")) { python -m venv "ml\.venv" }
        & "ml\.venv\Scripts\python.exe" -m pip install -r "ml\requirements.txt"
    } else {
        Write-Host "[i] Skipping ML Python venv setup (Python not found)." -ForegroundColor DarkGray
    }
}

Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host "  CropSight v2 - 1-Click Setup & Multi-Platform Launcher" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Green

Ensure-Git
Ensure-Flutter
& flutter config --enable-web --enable-windows-desktop | Out-Null
Configure-ExistingAndroidSdk

Write-Host "[*] Installing Flutter / Dart dependencies (flutter pub get)..." -ForegroundColor Cyan
& flutter pub get
if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed." }
Write-Host "[OK] All Flutter dependencies installed." -ForegroundColor Green

$defines = Get-DartDefines

switch ($Target.ToLowerInvariant()) {
    "setup-only" { exit 0 }
    "web"        { Launch-WebRelease; exit 0 }
    "web-dev"    { & flutter run -d chrome @defines; exit $LASTEXITCODE }
    "android"    { Launch-Android; exit $LASTEXITCODE }
    "windows"    { Ensure-WindowsCppToolchain; & flutter run -d windows @defines; exit $LASTEXITCODE }
    "build-web"  { & flutter build web --release @defines; exit $LASTEXITCODE }
    "build-apk"  { Ensure-AndroidSdk | Out-Null; & flutter build apk --release @defines; exit $LASTEXITCODE }
    "test"       { & flutter analyze; if ($LASTEXITCODE -eq 0) { & flutter test -r expanded }; exit $LASTEXITCODE }
}

Write-Host ""
Write-Host "Choose how to run or build CropSight v2 (missing SDKs/emulators auto-install):" -ForegroundColor White
Write-Host "  [1] Run on Web (Build & open in Chrome/Edge - fastest, zero heavy SDK)"
Write-Host "  [2] Run on Web Dev Mode (flutter run -d chrome, hot reload)"
Write-Host "  [3] Run on Android (auto-installs JDK 17 + Android SDK + Emulator if needed)"
Write-Host "  [4] Run on Windows Desktop (auto-installs VS C++ Build Tools if needed)"
Write-Host "  [5] Build Release Bundles (Web + Android APK)"
Write-Host "  [6] Install Optional ML (Python) & Backend (Node.js) deps"
Write-Host "  [7] Run Code Analyzer & Unit Tests"
Write-Host "  [0] Exit (setup complete)"
Write-Host ""
$choice = Read-Host "Select option [1-7, default=1]"
if ([string]::IsNullOrWhiteSpace($choice)) { $choice = "1" }

switch ($choice) {
    "1" { Launch-WebRelease }
    "2" { & flutter run -d chrome @defines }
    "3" { Launch-Android }
    "4" { Ensure-WindowsCppToolchain; & flutter run -d windows @defines }
    "5" {
        & flutter build web --release @defines
        if ($LASTEXITCODE -eq 0) {
            Ensure-AndroidSdk | Out-Null
            & flutter build apk --release @defines
        }
    }
    "6" { Setup-OptionalSubprojects }
    "7" {
        & flutter analyze
        if ($LASTEXITCODE -eq 0) { & flutter test -r expanded }
    }
    "0" { Write-Host "Setup complete." -ForegroundColor Green }
    default { Write-Host "Invalid option." -ForegroundColor Red; exit 1 }
}
