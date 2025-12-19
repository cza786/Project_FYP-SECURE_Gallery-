$ErrorActionPreference = "Continue"

# 1. Fix android/local.properties
Write-Host "🔧 Fixing local.properties..."
$content = @"
sdk.dir=C:\\Users\\Qasim Ali\\AppData\\Local\\Android\\Sdk
flutter.sdk=D:\\Scure-Gallery-main\\flutter_sdk\\flutter
flutter.buildMode=debug
flutter.versionName=1.0.0
flutter.versionCode=1
"@
Set-Content -Path "android\local.properties" -Value $content
Write-Host "✅ local.properties created."

# 2. Setup Environment
$flutterPath = "d:\Scure-Gallery-main\flutter_sdk\flutter\bin"
$javaPath = "C:\Program Files\Microsoft\jdk-17.0.17.10-hotspot"
$env:PATH = "$flutterPath;$javaPath\bin;$env:PATH"
$env:JAVA_HOME = $javaPath

# 3. Clean and Run
Write-Host "🧹 Cleaning build..."
flutter clean

Write-Host "🚀 Launching on Samsung Device..."
flutter run -d RF8N51P8X8M
