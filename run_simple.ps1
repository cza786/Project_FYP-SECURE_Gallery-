$ErrorActionPreference = "Continue"

# Define the correct path
$flutterPath = "d:\Scure-Gallery-main\flutter_sdk\flutter\bin"
$env:PATH = "$flutterPath;$env:PATH"

Write-Host "✅ Path configured."
Write-Host "📍 Flutter location: $flutterPath`n"

Write-Host "🔍 Searching for Android device..."
flutter devices

Write-Host "`n🚀 Attempting to run on Android..."
flutter run -d android
