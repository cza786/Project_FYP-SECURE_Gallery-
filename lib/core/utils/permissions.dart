import 'package:permission_handler/permission_handler.dart';

class PermissionManager {
  /// Request photo/storage permissions
  static Future<bool> requestPhotoPermission() async {
    // Request photos permission (Android 13+) or storage (older)
    PermissionStatus status = await Permission.photos.request();
    
    // If photos permission not available, try storage
    if (status.isDenied || status.isPermanentlyDenied) {
      status = await Permission.storage.request();
    }
    
    return status.isGranted || status.isLimited;
  }
  
  /// Check if photo permission is granted
  static Future<bool> hasPhotoPermission() async {
    final photosStatus = await Permission.photos.status;
    final storageStatus = await Permission.storage.status;
    
    return photosStatus.isGranted || 
           photosStatus.isLimited ||
           storageStatus.isGranted;
  }
  
  /// Open app settings if permission is denied
  static Future<void> openSettings() async {
    await openAppSettings();
  }
}
