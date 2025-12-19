import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:secure_gallery/core/services/photo_service.dart';
import 'package:secure_gallery/core/services/vault_service.dart';
import 'package:secure_gallery/core/utils/permissions.dart';
import 'package:secure_gallery/core/constants/colors.dart';
import 'package:secure_gallery/features/photos/widgets/photo_grid.dart';
import 'package:secure_gallery/features/photos/screens/photo_viewer_screen.dart';
import 'package:secure_gallery/features/tools/screens/duplicate_finder_screen.dart';

class PhotosScreen extends StatefulWidget {
  const PhotosScreen({super.key});

  @override
  State<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends State<PhotosScreen> {
  List<AssetEntity> _photos = [];
  bool _isLoading = true;
  bool _hasPermission = false;
  bool _isSelectionMode = false;
  Set<String> _selectedPhotoIds = {};
  AssetPathEntity? _selectedAlbum;
  List<AssetPathEntity> _albums = [];

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    setState(() {
      _isLoading = true;
    });

    // Check/request permissions
    final hasPermission = await PermissionManager.hasPhotoPermission();
    
    if (!hasPermission) {
      final granted = await PermissionManager.requestPhotoPermission();
      if (!granted) {
        setState(() {
          _hasPermission = false;
          _isLoading = false;
        });
        return;
      }
    }

    // Load albums
    try {
      _albums = await PhotoService.getAllAlbums();
      
      // Load photos from selected album or all
      List<AssetEntity> photos;
      if (_selectedAlbum != null) {
        photos = await PhotoService.getPhotosFromAlbum(_selectedAlbum!);
      } else {
        photos = await PhotoService.getAllPhotos();
      }
      
      setState(() {
        _photos = photos;
        _hasPermission = true;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _hasPermission = false;
      });
    }
  }



  Future<void> _lockSelectedPhotos() async {
    if (_selectedPhotoIds.isEmpty) return;

    final selectedPhotos = _photos
        .where((p) => _selectedPhotoIds.contains(p.id))
        .toList();

    // Show progress dialog
    if (!mounted) return;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => WillPopScope(
        onWillPop: () async => false,
        child: AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text('Locking ${selectedPhotos.length} photos...'),
            ],
          ),
        ),
      ),
    );

    // Encrypt all photos first (without deleting)
    int success = 0;
    final photoIdsToDelete = <String>[];
    
    for (final photo in selectedPhotos) {
      final locked = await VaultService.lockPhoto(photo, deleteAfter: false);
      if (locked) {
        success++;
        photoIdsToDelete.add(photo.id);
      }
    }

    // Now batch delete all at once (single permission prompt)
    if (photoIdsToDelete.isNotEmpty) {
      await VaultService.batchDeletePhotos(photoIdsToDelete);
    }

    if (mounted) {
      Navigator.pop(context); // Close progress dialog

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Locked $success of ${selectedPhotos.length} photos'),
          backgroundColor: AppColors.success,
        ),
      );

      setState(() {
        _isSelectionMode = false;
        _selectedPhotoIds.clear();
      });

      _loadPhotos(); // Refresh gallery
      
      // Notify vault to refresh if it's open
      VaultService.notifyPhotosLocked();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isSelectionMode 
            ? Text('${_selectedPhotoIds.length} selected')
            : Text(_selectedAlbum?.name ?? 'All Photos'),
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
            : PopupMenuButton<AssetPathEntity?>(
                icon: const Icon(Icons.folder_outlined),
                tooltip: 'Select Album',
                onSelected: (album) {
                  setState(() {
                    _selectedAlbum = album;
                  });
                  _loadPhotos();
                },
                itemBuilder: (context) {
                  return [
                    PopupMenuItem(
                      value: null,
                      child: Text(
                        'All Photos',
                        style: TextStyle(
                          fontWeight: _selectedAlbum == null 
                              ? FontWeight.bold 
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                    ..._albums.map((album) {
                      return PopupMenuItem(
                        value: album,
                        child: FutureBuilder<int>(
                          future: album.assetCountAsync,
                          builder: (context, snapshot) {
                            final count = snapshot.data ?? 0;
                            return Text(
                              '${album.name} ($count)',
                              style: TextStyle(
                                fontWeight: _selectedAlbum == album 
                                    ? FontWeight.bold 
                                    : FontWeight.normal,
                              ),
                            );
                          },
                        ),
                      );
                    }),
                  ];
                },
              ),
        actions: [
          if (_isSelectionMode) ...[
            if (_selectedPhotoIds.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.lock),
                onPressed: _lockSelectedPhotos,
                tooltip: 'Lock Selected',
              ),
            IconButton(
              icon: const Icon(Icons.select_all),
              onPressed: () {
                setState(() {
                  if (_selectedPhotoIds.length == _photos.length) {
                    _selectedPhotoIds.clear();
                  } else {
                    _selectedPhotoIds = _photos.map((p) => p.id).toSet();
                  }
                });
              },
              tooltip: 'Select All',
            ),
          ] else ...[
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () {
                // TODO: Implement search
              },
            ),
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
              icon: const Icon(Icons.content_copy),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const DuplicateFinderScreen(),
                  ),
                );
              },
            ),
          ],
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (!_hasPermission) {
      return _buildPermissionDenied();
    }

    if (_photos.isEmpty) {
      return _buildEmptyState();
    }

    return PhotoGrid(
      photos: _photos,
      isSelectionMode: _isSelectionMode,
      selectedPhotoIds: _selectedPhotoIds,
      onPhotoTap: (photo) {
        if (_isSelectionMode) {
          setState(() {
            if (_selectedPhotoIds.contains(photo.id)) {
              _selectedPhotoIds.remove(photo.id);
            } else {
              _selectedPhotoIds.add(photo.id);
            }
          });
        } else {
          final index = _photos.indexOf(photo);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PhotoViewerScreen(
                asset: photo,
                allPhotos: _photos,
                initialIndex: index,
              ),
            ),
          ).then((_) => _loadPhotos()); // Refresh after returning
        }
      },
    );
  }

  Widget _buildPermissionDenied() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.photo_library_outlined,
              size: 80,
              color: Colors.grey,
            ),
            const SizedBox(height: 24),
            const Text(
              'Permission Required',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'We need permission to access your photos to display them in the gallery.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () async {
                await PermissionManager.openSettings();
              },
              icon: const Icon(Icons.settings),
              label: const Text('Open Settings'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.photo_library_outlined,
            size: 80,
            color: Colors.grey,
          ),
          SizedBox(height: 24),
          Text(
            'No Photos Found',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Your gallery is empty',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}
