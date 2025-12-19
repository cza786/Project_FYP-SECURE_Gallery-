$ErrorActionPreference = "Stop"

$flutterZipUrl = "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.24.5-stable.zip"
$installDir = "d:\Scure-Gallery-main\flutter_sdk"
$zipPath = "$installDir\flutter.zip"

# Create install directory
if (-not (Test-Path $installDir)) {
    New-Item -ItemType Directory -Force -Path $installDir | Out-Null
}

# Cleanup potential partial downloads
if (Test-Path $zipPath) {
    Remove-Item $zipPath -Force
}

# Download Flutter with BitsTransfer (More reliable for large files)
Write-Host "Downloading Flutter SDK..."
Start-BitsTransfer -Source $flutterZipUrl -Destination $zipPath

# Extract Flutter
Write-Host "Extracting Flutter SDK..."
Expand-Archive -Path $zipPath -DestinationPath $installDir -Force
Write-Host "Extraction complete."

# Cleanup Zip
Remove-Item $zipPath

# Function to update system PATH (Persistent)
function Add-ToPath {
    param([string]$PathToAdd)
    $currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($currentPath -notlike "*$PathToAdd*") {
        [Environment]::SetEnvironmentVariable("Path", "$currentPath;$PathToAdd", "User")
        Write-Host "Added to User PATH: $PathToAdd"
    }
}

$binPath = "$installDir\flutter\bin"
Add-ToPath $binPath

# Update current session PATH too
$env:PATH = "$binPath;$env:PATH"

# Verify
Write-Host "Verifying..."
flutter --version
flutter pub get

Write-Host "Setup Complete! Restart your terminal to use 'flutter' command globally."
