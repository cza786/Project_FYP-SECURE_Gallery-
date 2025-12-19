$ErrorActionPreference = "Stop"

$flutterZipUrl = "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.24.5-stable.zip"
$installDir = "d:\Scure-Gallery-main\flutter_sdk"
$zipPath = "$installDir\flutter.zip"

# Create install directory
if (-not (Test-Path $installDir)) {
    New-Item -ItemType Directory -Force -Path $installDir | Out-Null
    Write-Host "Created directory: $installDir"
}

# Check if Flutter is already installed there
if (Test-Path "$installDir\flutter\bin\flutter.bat") {
    Write-Host "Flutter already installed in $installDir"
} else {
    # Download Flutter
    if (-not (Test-Path $zipPath)) {
        Write-Host "Downloading Flutter SDK... (This may take a while)"
        Invoke-WebRequest -Uri $flutterZipUrl -OutFile $zipPath
        Write-Host "Download complete."
    }

    # Extract Flutter
    Write-Host "Extracting Flutter SDK..."
    Expand-Archive -Path $zipPath -DestinationPath $installDir -Force
    Write-Host "Extraction complete."

    # Cleanup Zip
    Remove-Item $zipPath
}

# Add to PATH (Local Session)
$env:PATH = "$installDir\flutter\bin;$env:PATH"
Write-Host "Added Flutter to PATH: $installDir\flutter\bin"

# Verify
Write-Host "Verifying Flutter..."
flutter --version

# Run Doctor
Write-Host "Running Flutter Doctor..."
flutter doctor

# Run Pub Get
Write-Host "Running flutter pub get..."
flutter pub get

Write-Host "Setup Complete! You can now run 'flutter run'"
