# 🚀 Flutter Installation & Setup Guide

## ❌ Current Issue
**Error:** `flutter: The term 'flutter' is not recognized`

**Reason:** Flutter SDK is not installed or not in system PATH

---

## ✅ Solution Options

### **Option 1: Install Flutter SDK (RECOMMENDED)**

#### **Step 1: Download Flutter**
1. Visit: https://docs.flutter.dev/get-started/install/windows
2. Download: **Flutter SDK (Stable)**
3. Or direct download: https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.24.5-stable.zip

#### **Step 2: Extract Flutter**
```powershell
# Extract the ZIP file to a location like:
C:\flutter
# or
C:\src\flutter
# or
D:\flutter
```

⚠️ **Important:** Do NOT install in `C:\Program Files\` (requires admin permissions)

#### **Step 3: Add Flutter to PATH**

**Method A: Using PowerShell (Temporary - Current Session Only)**
```powershell
$env:PATH += ";C:\flutter\bin"
```

**Method B: Using System Settings (Permanent - Recommended)**
1. Press `Win + X` → Select "System"
2. Click "Advanced system settings"
3. Click "Environment Variables"
4. Under "User variables", select "Path" → Click "Edit"
5. Click "New" → Add: `C:\flutter\bin`
6. Click "OK" on all dialogs
7. **Restart PowerShell/Terminal**

#### **Step 4: Verify Installation**
```powershell
# Close and reopen PowerShell, then run:
flutter --version
flutter doctor
```

#### **Step 5: Install Dependencies**
```powershell
cd d:\Scure-Gallery-main\Scure-Gallery-main
flutter pub get
```

#### **Step 6: Run Project**
```powershell
flutter run
```

---

### **Option 2: Use Helper Script (If Flutter Already Installed Somewhere)**

If you already have Flutter installed but it's not in PATH:

```powershell
# Run the helper script:
cd d:\Scure-Gallery-main\Scure-Gallery-main
.\run_flutter.ps1
```

The script will search common Flutter locations and run the project.

---

### **Option 3: Manual Flutter Path (Quick Test)**

If you know where Flutter is installed:

```powershell
# Replace with your actual Flutter path:
C:\flutter\bin\flutter.bat pub get
C:\flutter\bin\flutter.bat run
```

---

## 🔍 Troubleshooting

### **Issue: "flutter doctor" shows errors**

**Common fixes:**

1. **Android SDK not found:**
   ```powershell
   flutter doctor --android-licenses
   ```

2. **Visual Studio not found (Windows):**
   - Install Visual Studio 2022 Community
   - Include "Desktop development with C++"

3. **Chrome not found:**
   - Install Google Chrome (for web development)

### **Issue: "PATH not updating"**

**Solution:**
1. Completely close all PowerShell/CMD windows
2. Reopen PowerShell
3. Test: `flutter --version`

### **Issue: "Permission denied"**

**Solution:**
```powershell
# Run PowerShell as Administrator
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
```

---

## 📱 Running on Device/Emulator

### **Android:**
```powershell
# List devices
flutter devices

# Run on connected device
flutter run

# Run on specific device
flutter run -d <device-id>
```

### **Windows Desktop:**
```powershell
flutter run -d windows
```

### **Web:**
```powershell
flutter run -d chrome
```

---

## 🎯 Quick Start After Flutter Installation

```powershell
# 1. Navigate to project
cd d:\Scure-Gallery-main\Scure-Gallery-main

# 2. Get dependencies
flutter pub get

# 3. Check for issues
flutter doctor

# 4. Run project
flutter run
```

---

## 📋 System Requirements

### **Minimum:**
- **OS:** Windows 10 or later (64-bit)
- **Disk Space:** 2.5 GB (Flutter SDK + tools)
- **Tools:** Git for Windows
- **PowerShell:** 5.0 or newer

### **For Android Development:**
- **Android Studio** or **Android SDK**
- **Java JDK** 11 or later

### **For Windows Desktop:**
- **Visual Studio 2022** with C++ tools

---

## 🔗 Helpful Links

- **Flutter Installation:** https://docs.flutter.dev/get-started/install/windows
- **Flutter Doctor:** https://docs.flutter.dev/get-started/install/windows#run-flutter-doctor
- **Android Setup:** https://docs.flutter.dev/get-started/install/windows#android-setup
- **VS Code Setup:** https://docs.flutter.dev/get-started/editor?tab=vscode

---

## ⚡ Alternative: Use Online IDE (No Installation)

If you want to test without installing Flutter:

1. **DartPad** (Dart/Flutter online): https://dartpad.dev
2. **FlutLab** (Full Flutter IDE): https://flutlab.io
3. **Zapp** (Flutter online): https://zapp.run

⚠️ **Note:** These won't support all features (like Supabase, native plugins)

---

## 📞 Need Help?

- **Flutter Discord:** https://discord.gg/flutter
- **Stack Overflow:** https://stackoverflow.com/questions/tagged/flutter
- **Flutter Docs:** https://docs.flutter.dev

---

## ✅ Next Steps After Installation

1. ✅ Install Flutter SDK
2. ✅ Add to PATH
3. ✅ Run `flutter doctor`
4. ✅ Run `flutter pub get`
5. ✅ Setup Supabase database (see `QUICK_START.md`)
6. ✅ Run `flutter run`

**Good luck! 🚀**
