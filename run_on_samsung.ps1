$ErrorActionPreference = "Continue"

# --- CONFIGURATION ---
$flutterPath = "d:\Scure-Gallery-main\flutter_sdk\flutter\bin"
$javaPath = "C:\Program Files\Microsoft\jdk-17.0.17.10-hotspot"
$projectPath = "d:\Scure-Gallery-main\Scure-Gallery-main"
$deviceID = "RF8N51P8X8M"

# --- SETUP ENVIRONMENT ---
$env:PATH = "$flutterPath;$env:PATH"
$env:JAVA_HOME = $javaPath
$env:PATH = "$javaPath\bin;$env:PATH"

Write-Host "✅ Environment Configured"
Write-Host "📍 Flutter: $flutterPath"
Write-Host "☕ Java: $javaPath"

# --- RUN APP ---
Set-Location $projectPath
Write-Host "📂 Project: $(Get-Location)"

Write-Host "🚀 Launching on Samsung Device ($deviceID)..."
Write-Host "This process will take a few minutes (building Gradle)..."

& "$flutterPath\flutter.bat" run -d $deviceID
