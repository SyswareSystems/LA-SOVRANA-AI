# Floware Order - make the Google Play upload key (run ONCE)
#   powershell -ExecutionPolicy Bypass -File .\make-release-key.ps1
# Creates C:\keys\floware-upload.jks and android\key.properties.
# BACK UP C:\keys\floware-upload.jks AND THE PASSWORD (e.g. USB stick + password manager).
# Without them you cannot update the app on Google Play (Google can reset it, but it takes days).

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

$keyFile = "C:\keys\floware-upload.jks"
if (Test-Path $keyFile) { Write-Host "$keyFile already exists - not replacing it." -ForegroundColor Yellow; exit 1 }

# Find keytool (Android Studio's Java first)
$candidates = @(
    "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe",
    "$env:LOCALAPPDATA\Programs\Android Studio\jbr\bin\keytool.exe",
    $(if ($env:JAVA_HOME) { "$env:JAVA_HOME\bin\keytool.exe" })
) + (Get-ChildItem "$env:USERPROFILE\.jdks\*\bin\keytool.exe" -ErrorAction SilentlyContinue | ForEach-Object FullName)
$keytool = $candidates | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $keytool) { $k = Get-Command keytool -ErrorAction SilentlyContinue; if ($k) { $keytool = $k.Source } }
if (-not $keytool) { Write-Host "keytool not found. Install Android Studio, then run this again." -ForegroundColor Red; exit 1 }
Write-Host "Using $keytool"

$p1 = Read-Host "Choose a key password (at least 8 characters)" -AsSecureString
$p2 = Read-Host "Type it again" -AsSecureString
$plain1 = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($p1))
$plain2 = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($p2))
if ($plain1 -ne $plain2) { Write-Host "The passwords are different." -ForegroundColor Red; exit 1 }
if ($plain1.Length -lt 8) { Write-Host "Use at least 8 characters." -ForegroundColor Red; exit 1 }

New-Item -ItemType Directory -Force "C:\keys" | Out-Null
& $keytool -genkeypair -v -keystore $keyFile -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload `
    -storepass $plain1 -keypass $plain1 `
    -dname "CN=Sysware Systems Limited, O=Sysware Systems Limited, L=Eastbourne, C=GB"
if ($LASTEXITCODE -ne 0) { Write-Host "keytool failed." -ForegroundColor Red; exit 1 }

$props = "storePassword=$plain1`r`nkeyPassword=$plain1`r`nkeyAlias=upload`r`nstoreFile=C:\\keys\\floware-upload.jks`r`n"
[System.IO.File]::WriteAllText("$PSScriptRoot\android\key.properties", $props, (New-Object System.Text.UTF8Encoding $false))

Write-Host ""
Write-Host "Upload key made: $keyFile" -ForegroundColor Green
Write-Host "Settings written: android\key.properties (never share or upload it)." -ForegroundColor Green
Write-Host "BACK UP C:\keys\floware-upload.jks and the password now." -ForegroundColor Yellow
Write-Host "Then build for Google Play:  flutter build appbundle" -ForegroundColor Green
