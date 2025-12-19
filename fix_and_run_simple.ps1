$ErrorActionPreference = "Continue"

Write-Host "Fixing local.properties..."
$content = "sdk.dir=C:/Users/Qasim Ali/AppData/Local/Android/Sdk`nflutter.sdk=D:/Scure-Gallery-main/flutter_sdk/flutter`nflutter.buildMode=debug`nflutter.versionName=1.0.0`nflutter.versionCode=1"
Set-Content -Path "android/local.properties" -Value $content

Write-Host "Setting up environment..."
$flutterPath = "d:\Scure-Gallery-main\flutter_sdk\flutter\bin"
$javaPath = "C:\Program Files\Microsoft\jdk-17.0.17.10-hotspot"
$env:PATH = $flutterPath + ";" + $javaPath + "\bin;" + $env:PATH
$env:JAVA_HOME = $javaPath

Write-Host "Cleaning build..."
flutter clean

Write-Host "Running app..."
flutter run -d RF8N51P8X8M
