$ErrorActionPreference = "Stop"
$flutterBin = "d:\Scure-Gallery-main\flutter_sdk\flutter\bin"
$env:PATH = "$flutterBin;$env:PATH"

Write-Host "Checking for connected devices..."
$devices = flutter devices
$devices | Out-String | Write-Host

if ($devices -match "No devices found") {
    Write-Host "❌ No device found!" -ForegroundColor Red
    Write-Host "1. Ensure USB Debugging is ON (Settings > Developer Options)"
    Write-Host "2. Reconnect the USB cable"
    Write-Host "3. Unlock your phone and allow the connection"
} else {
    Write-Host "✅ Device detected! Starting app..." -ForegroundColor Green
    flutter run
}
