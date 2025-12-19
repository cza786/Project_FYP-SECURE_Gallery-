$ErrorActionPreference = "Continue"
$flutterBin = "d:\Scure-Gallery-main\flutter_sdk\flutter\bin"
$env:PATH = "$flutterBin;$env:PATH"

Write-Host "🔍 checking Flutter setup..."
flutter --version

Write-Host "`n📱 Checking connected devices..."
flutter devices

Write-Host "`n🩺 Running Flutter Doctor (checking Android setup)..."
flutter doctor
