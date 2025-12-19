# Flutter Run Helper Script
# Use this if Flutter is not in PATH

# Method 1: If you know Flutter location, update this path:
# $FLUTTER_PATH = "C:\flutter\bin\flutter.bat"

# Method 2: Search for Flutter
Write-Host "Searching for Flutter installation..."

$possiblePaths = @(
    "C:\flutter\bin\flutter.bat",
    "C:\src\flutter\bin\flutter.bat",
    "$env:USERPROFILE\flutter\bin\flutter.bat",
    "D:\flutter\bin\flutter.bat"
)

$flutterPath = $null
foreach ($path in $possiblePaths) {
    if (Test-Path $path) {
        $flutterPath = $path
        Write-Host "✅ Found Flutter at: $path" -ForegroundColor Green
        break
    }
}

if ($flutterPath) {
    Write-Host "`nRunning: flutter pub get..." -ForegroundColor Cyan
    & $flutterPath pub get
    
    Write-Host "`nRunning: flutter run..." -ForegroundColor Cyan
    & $flutterPath run
} else {
    Write-Host "❌ Flutter not found!" -ForegroundColor Red
    Write-Host "`nPlease install Flutter from: https://docs.flutter.dev/get-started/install/windows" -ForegroundColor Yellow
    Write-Host "`nOr update the `$FLUTTER_PATH variable in this script with your Flutter location." -ForegroundColor Yellow
}
