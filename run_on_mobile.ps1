$ErrorActionPreference = "Continue"

# Define the correct path
$flutterPath = "d:\Scure-Gallery-main\flutter_sdk\flutter\bin"

# Add to current session path
$env:PATH = "$flutterPath;$env:PATH"

Write-Host "✅ Path configured."
Write-Host "📍 Flutter location: $flutterPath`n"

Write-Host "🔍 Searching for Android device..."
$devices = flutter devices
$devices | Out-Host

# Check if any android device is found
if ($devices -match "android" -or $devices -match "SM-" -or $devices -match "Pixel") {
    Write-Host "`n📱 Android device DETECTED!" -ForegroundColor Green
    Write-Host "🚀 Starting App... (This may take a few minutes for the first build)"
    
    # Run specifically on the first available device, hoping it's the phone
    flutter run
} else {
    Write-Host "`n❌ No Android device detected." -ForegroundColor Red
    Write-Host "Please check:"
    Write-Host "1. USB Cable is connected"
    Write-Host "2. Developer Options > USB Debugging is ON"
    Write-Host "3. Try reconnecting the cable"
}
