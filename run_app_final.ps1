$ErrorActionPreference = "Stop"
$flutterBin = "d:\Scure-Gallery-main\flutter_sdk\flutter\bin"
$env:PATH = "$flutterBin;$env:PATH"

Write-Host "Checking Flutter version..."
flutter --version

Write-Host "`nGetting packages..."
flutter pub get

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n✅ Dependencies installed!" -ForegroundColor Green
    
    Write-Host "`nLaunching app on your device..."
    flutter run
} else {
    Write-Host "`n❌ Failed to get packages." -ForegroundColor Red
}
