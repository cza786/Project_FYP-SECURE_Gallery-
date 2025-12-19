import 'dart:typed_data';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:secure_gallery/core/services/encryption_service.dart';
import 'package:secure_gallery/core/services/vault_service.dart';
import 'package:secure_gallery/core/constants/colors.dart';
import 'package:secure_gallery/features/vault/screens/pin_setup_screen.dart';
import 'package:secure_gallery/features/vault/screens/pin_auth_screen.dart';
import 'package:secure_gallery/features/cloud_vault/screens/cloud_auth_screen.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  bool _isSetup = false;
  bool _isAuthenticated = false;
  bool _isLoading = true;
  List<VaultPhoto> _lockedPhotos = [];
  StreamSubscription? _updateSubscription;
  bool _isSelectionMode = false;
  Set<String> _selectedPhotoIds = {};
  final Map<String, Uint8List> _thumbnailCache = {};

  @override
  void initState() {
    super.initState();
    _checkSetup();
    
    // Listen for photo locks
    _updateSubscription = VaultService.updateStream.listen((_) {
      if (_isAuthenticated && !_isSelectionMode) {
        _loadVaultPhotos();
      }
    });
  }

  @override
  void dispose() {
    _updateSubscription?.cancel();
    super.dispose();
  }

  Future<void> _checkSetup() async {
    final isSetup = await EncryptionService.isSetup();
    setState(() {
      _isSetup = isSetup;
      _isLoading = false;
    });
  }

  Future<void> _setupPin() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const PinSetupScreen(),
      ),
    );

    if (result == true) {
      setState(() {
        _isSetup = true;
      });
    }
  }

  Future<void> _authenticate() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const PinAuthScreen(
          title: 'Unlock Vault',
        ),
      ),
    );

    if (result == true) {
      setState(() {
        _isAuthenticated = true;
      });
      _loadVaultPhotos();
    }
  }

  Future<void> _loadVaultPhotos() async {
    final photos = await VaultService.getLockedPhotos();
    
    // Preload all thumbnails to avoid FutureBuilder rebuilds
    for (final photo in photos) {
      if (!_thumbnailCache.containsKey(photo.id)) {
        final thumbnail = await VaultService.getDecryptedThumbnail(photo.id);
        if (thumbnail != null) {
          _thumbnailCache[photo.id] = thumbnail;
        }
      }
    }
    
    setState(() {
      _lockedPhotos = photos;
    });
  }

  Future<void> _unlockSelectedPhotos() async {
    if (_selectedPhotoIds.isEmpty) return;

    final selectedPhotos = _lockedPhotos
        .where((p) => _selectedPhotoIds.contains(p.id))
        .toList();

    // Show progress dialog
    if (!mounted) return;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text('Unlocking ${selectedPhotos.length} photos...'),
          ],
        ),
      ),
    );

    int success = 0;
    for (final photo in selectedPhotos) {
      final message = await VaultService.unlockPhoto(photo.id);
      if (message != null) success++;
    }

    if (mounted) {
      Navigator.pop(context); // Close progress

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unlocked $success of ${selectedPhotos.length} photos\n\nCheck DCIM/Unlocked Photos folder'),
          backgroundColor: AppColors.success,
          duration: const Duration(seconds: 4),
        ),
      );

      setState(() {
        _isSelectionMode = false;
        _selectedPhotoIds.clear();
      });

      _loadVaultPhotos();
    }
  }

  Future<void> _deleteSelectedPhotos() async {
    if (_selectedPhotoIds.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Photos'),
        content: Text('Permanently delete ${_selectedPhotoIds.length} photos from vault?\n\nThis cannot be undone!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final vaultDir = await VaultService.getVaultDirectory();
    int deleted = 0;

    for (final photoId in _selectedPhotoIds) {
      try {
        final encFile = File('${vaultDir.path}/$photoId.enc');
        final metaFile = File('${vaultDir.path}/$photoId.meta');
        
        if (await encFile.exists()) await encFile.delete();
        if (await metaFile.exists()) await metaFile.delete();
        deleted++;
      } catch (e) {
        print('Delete error: $e');
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deleted $deleted photos'),
          backgroundColor: AppColors.success,
        ),
      );

      // Clear thumbnails from cache
      for (final photoId in _selectedPhotoIds) {
        _thumbnailCache.remove(photoId);
      }

      setState(() {
        _isSelectionMode = false;
        _selectedPhotoIds.clear();
      });

      _loadVaultPhotos();
      VaultService.clearCache();
    }
  }

  Future<void> _unlockPhoto(VaultPhoto photo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unlock Photo'),
        content: const Text(
          'The photo will be decrypted and saved to DCIM/Unlocked Photos folder.\n\n'
          'You can find it in your gallery app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Unlock'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final message = await VaultService.unlockPhoto(photo.id);

    if (mounted) {
      if (message != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
        _loadVaultPhotos();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to unlock photo'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isSelectionMode
            ? Text('${_selectedPhotoIds.length} selected')
            : const Text('Vault'),
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _isSelectionMode = false;
                    _selectedPhotoIds.clear();
                  });
                },
              )
            : null,
        actions: [
          if (_isAuthenticated && !_isSelectionMode) ...[
            if (_lockedPhotos.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.select_all),
                onPressed: () {
                  setState(() {
                    _isSelectionMode = true;
                  });
                },
                tooltip: 'Select Photos',
              ),
            IconButton(
              icon: const Icon(Icons.lock),
              onPressed: () {
                setState(() {
                  _isAuthenticated = false;
                });
              },
            ),
          ],
          if (_isSelectionMode) ...[
            if (_selectedPhotoIds.isNotEmpty) ...[
              IconButton(
                icon: const Icon(Icons.lock_open),
                onPressed: _unlockSelectedPhotos,
                tooltip: 'Unlock Selected',
              ),
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: _deleteSelectedPhotos,
                tooltip: 'Delete Selected',
              ),
            ],
            IconButton(
              icon: const Icon(Icons.select_all),
              onPressed: () {
                setState(() {
                  if (_selectedPhotoIds.length == _lockedPhotos.length) {
                    _selectedPhotoIds.clear();
                  } else {
                    _selectedPhotoIds = _lockedPhotos.map((p) => p.id).toSet();
                  }
                });
              },
              tooltip: 'Select All',
            ),
          ],
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!_isSetup) {
      return _buildSetupView();
    }

    if (!_isAuthenticated) {
      return _buildLockedView();
    }

    return _buildVaultContent();
  }

  Widget _buildSetupView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline,
                size: 80,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Secure Vault',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Protect your private photos with encryption',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 48),
            ElevatedButton.icon(
              onPressed: _setupPin,
              icon: const Icon(Icons.security),
              label: const Text('Set Up Local PIN'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CloudSignInScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.cloud),
              label: const Text('Cloud Vault'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              '• Secure Encryption\n• PIN Protection\n• Photos stored securely',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLockedView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.lock,
              size: 80,
              color: AppColors.primary,
            ),
            const SizedBox(height: 32),
            const Text(
              'Vault Locked',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Enter your PIN to access locked photos',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 48),
            ElevatedButton.icon(
              onPressed: _authenticate,
              icon: const Icon(Icons.lock_open),
              label: const Text('Unlock Vault'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CloudSignInScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.cloud),
              label: const Text('Cloud Vault'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVaultContent() {
    if (_lockedPhotos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.photo_library_outlined,
              size: 80,
              color: Colors.grey[600],
            ),
            const SizedBox(height: 24),
            const Text(
              'No Locked Photos',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                'Lock photos from the photo viewer to keep them secure',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[400],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _lockedPhotos.length,
      itemBuilder: (context, index) {
        final photo = _lockedPhotos[index];
        return _buildPhotoTile(photo);
      },
    );
  }

  Widget _buildPhotoTile(VaultPhoto photo) {
    final isSelected = _selectedPhotoIds.contains(photo.id);
    
    return GestureDetector(
      onTap: () {
        if (_isSelectionMode) {
          setState(() {
            if (isSelected) {
              _selectedPhotoIds.remove(photo.id);
            } else {
              _selectedPhotoIds.add(photo.id);
            }
          });
        } else {
          _viewPhoto(photo);
        }
      },
      onLongPress: () {
        if (!_isSelectionMode) {
          setState(() {
            _isSelectionMode = true;
            _selectedPhotoIds.add(photo.id);
          });
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(color: AppColors.primary, width: 3)
              : null,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: _thumbnailCache.containsKey(photo.id)
                  ? Image.memory(
                      _thumbnailCache[photo.id]!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Center(
                          child: Icon(Icons.broken_image, color: Colors.grey[600]),
                        );
                      },
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.lock, color: Colors.grey[600], size: 32),
                          const SizedBox(height: 4),
                          Text(
                            'Loading...',
                            style: TextStyle(color: Colors.grey[600], fontSize: 10),
                          ),
                        ],
                      ),
                    ),
            ),
            if (_isSelectionMode)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected 
                        ? AppColors.primary 
                        : Colors.white.withOpacity(0.7),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : Colors.grey,
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(
                          Icons.check,
                          size: 16,
                          color: Colors.white,
                        )
                      : null,
                ),
              )
            else
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _viewPhoto(VaultPhoto photo) async {
    final imageData = await VaultService.getDecryptedThumbnail(photo.id);
    
    if (imageData == null || !mounted) return;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: Image.memory(imageData),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _unlockPhoto(photo);
                    },
                    icon: const Icon(Icons.lock_open),
                    label: const Text('Unlock'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPhotoOptions(VaultPhoto photo) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.lock_open),
              title: const Text('Unlock Photo'),
              onTap: () {
                Navigator.pop(context);
                _unlockPhoto(photo);
              },
            ),
          ],
        );
      },
    );
  }
}
