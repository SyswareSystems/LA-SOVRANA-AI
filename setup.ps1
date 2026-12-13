# Floware Order - first-time setup (Windows PowerShell)
# Run in this folder:   powershell -ExecutionPolicy Bypass -File .\setup.ps1
# It creates the Android/iOS project files Flutter needs (your lib\ code and AndroidManifest.xml are kept),
# downloads the packages and makes the app icon from assets\icon.png.

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

Write-Host "1/4  Checking Flutter..." -ForegroundColor Magenta
flutter --version

Write-Host "2/4  Creating the Android and iOS project files..." -ForegroundColor Magenta
# Existing files (lib\, pubspec.yaml, android\app\src\main\AndroidManifest.xml) are NOT overwritten.
flutter create --org uk.co.flowares --project-name floware_order --platforms=android,ios .

Write-Host "3/4  Downloading packages..." -ForegroundColor Magenta
flutter pub get

Write-Host "4/4  Making the app icon from the logo..." -ForegroundColor Magenta
dart run flutter_launcher_icons

# flutter create adds a sample test that does not match this app; remove it.
if (Test-Path ".\test\widget_test.dart") { Remove-Item ".\test\widget_test.dart" }

Write-Host ""
Write-Host "Done. Connect an Android phone (USB debugging on) and run:  flutter run" -ForegroundColor Green
Write-Host "Push notifications: see README.md, step 4 (flutterfire configure)." -ForegroundColor Yellow
