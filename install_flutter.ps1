# Flutter SDK Installation Script
# This script downloads and sets up Flutter SDK for Windows

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Flutter SDK Installation Script" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

# Create installation directory
$installDir = "C:\flutter"
Write-Host "Installation directory: $installDir" -ForegroundColor Yellow

# Check if directory already exists
if (Test-Path $installDir) {
    Write-Host "Flutter directory already exists at $installDir" -ForegroundColor Yellow
    $response = Read-Host "Do you want to remove it and reinstall? (y/n)"
    if ($response -eq 'y') {
        Write-Host "Removing existing Flutter directory..." -ForegroundColor Yellow
        Remove-Item -Path $installDir -Recurse -Force
    } else {
        Write-Host "Installation cancelled." -ForegroundColor Red
        exit 1
    }
}

# Download Flutter SDK
$flutterUrl = "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.24.5-stable.zip"
$zipFile = "$env:TEMP\flutter_sdk.zip"

Write-Host ""
Write-Host "Downloading Flutter SDK (this may take a few minutes)..." -ForegroundColor Cyan
Write-Host "URL: $flutterUrl" -ForegroundColor Gray

try {
    # Use WebClient for better progress display
    $webClient = New-Object System.Net.WebClient
    $webClient.DownloadFile($flutterUrl, $zipFile)
    Write-Host "✅ Download completed!" -ForegroundColor Green
} catch {
    Write-Host "❌ Download failed: $_" -ForegroundColor Red
    exit 1
}

# Extract Flutter SDK
Write-Host ""
Write-Host "Extracting Flutter SDK to C:\..." -ForegroundColor Cyan

try {
    Expand-Archive -Path $zipFile -DestinationPath "C:\" -Force
    Write-Host "✅ Extraction completed!" -ForegroundColor Green
} catch {
    Write-Host "❌ Extraction failed: $_" -ForegroundColor Red
    Remove-Item -Path $zipFile -Force
    exit 1
}

# Clean up zip file
Remove-Item -Path $zipFile -Force
Write-Host "Cleaned up temporary files" -ForegroundColor Gray

# Add Flutter to PATH
Write-Host ""
Write-Host "Adding Flutter to PATH..." -ForegroundColor Cyan

$flutterBinPath = "C:\flutter\bin"
$currentPath = [Environment]::GetEnvironmentVariable("Path", "User")

if ($currentPath -notlike "*$flutterBinPath*") {
    $newPath = "$currentPath;$flutterBinPath"
    [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
    Write-Host "✅ Flutter added to PATH!" -ForegroundColor Green
} else {
    Write-Host "Flutter is already in PATH" -ForegroundColor Yellow
}

# Update current session PATH
$env:Path = "$env:Path;$flutterBinPath"

Write-Host ""
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Installation Complete!" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

# Run Flutter doctor
Write-Host "Running flutter doctor..." -ForegroundColor Cyan
Write-Host ""

& "$flutterBinPath\flutter.bat" doctor

Write-Host ""
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Next Steps:" -ForegroundColor Yellow
Write-Host "1. Close and reopen PowerShell/Terminal" -ForegroundColor White
Write-Host "2. Run: flutter --version" -ForegroundColor White
Write-Host "3. Run: flutter doctor" -ForegroundColor White
Write-Host "4. Navigate to your project and run: flutter pub get" -ForegroundColor White
Write-Host "==========================================" -ForegroundColor Cyan
