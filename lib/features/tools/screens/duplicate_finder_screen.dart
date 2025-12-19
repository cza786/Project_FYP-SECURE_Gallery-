import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:secure_gallery/core/services/photo_service.dart';
import 'package:secure_gallery/core/services/duplicate_service.dart';
import 'package:secure_gallery/core/utils/permissions.dart';
import 'package:secure_gallery/models/duplicate_group.dart';
import 'package:secure_gallery/features/tools/widgets/duplicate_group_card.dart';
import 'package:secure_gallery/core/constants/colors.dart';

class DuplicateFinderScreen extends StatefulWidget {
  const DuplicateFinderScreen({super.key});

  @override
  State<DuplicateFinderScreen> createState() => _DuplicateFinderScreenState();
}

class _DuplicateFinderScreenState extends State<DuplicateFinderScreen> {
  bool _isScanning = false;
  bool _hasScanned = false;
  int _currentProgress = 0;
  int _totalPhotos = 0;
  List<DuplicateGroup> _duplicateGroups = [];
  List<AssetEntity> _allPhotos = [];
  double _similarityThreshold = 95.0; // Default 95%
  AssetPathEntity? _selectedAlbum; // null = all photos

  @override
  void initState() {
    super.initState();
    _showScanOptions();
  }

  Future<void> _showScanOptions() async {
    // Get all albums
    final hasPermission = await PermissionManager.hasPhotoPermission();
    if (!hasPermission) {
      final granted = await PermissionManager.requestPhotoPermission();
      if (!granted) {
        if (mounted) Navigator.pop(context);
        return;
      }
    }

    final albums = await PhotoService.getAllAlbums();
    
    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Scan Options'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select Folder:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                DropdownButton<AssetPathEntity?>(
                  isExpanded: true,
                  value: _selectedAlbum,
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('All Photos'),
                    ),
                    ...albums.map((album) {
                      return DropdownMenuItem(
                        value: album,
                        child: FutureBuilder<int>(
                          future: album.assetCountAsync,
                          builder: (context, snapshot) {
                            final count = snapshot.data ?? 0;
                            return Text('${album.name} ($count)');
                          },
                        ),
                      );
                    }),
                  ],
                  onChanged: (album) {
                    setDialogState(() {
                      _selectedAlbum = album;
                    });
                  },
                ),
                const SizedBox(height: 24),
                const Text(
                  'Similarity Threshold:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Slider(
                        value: _similarityThreshold,
                        min: 85.0,
                        max: 100.0,
                        divisions: 15,
                        label: '${_similarityThreshold.toStringAsFixed(0)}%',
                        onChanged: (value) {
                          setDialogState(() {
                            _similarityThreshold = value;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: 50,
                      child: Text(
                        '${_similarityThreshold.toStringAsFixed(0)}%',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _similarityThreshold >= 95
                      ? '95-100%: Strict (fewer false matches)'
                      : '85-94%: Loose (may include false matches)',
                  style: TextStyle(
                    fontSize: 12,
                    color: _similarityThreshold >= 95
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context); // Exit duplicate finder
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() {}); // Update main state
                  _startScan();
                },
                child: const Text('Start Scan'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _startScan() async {
    setState(() {
      _isScanning = true;
      _hasScanned = false;
      _currentProgress = 0;
      _totalPhotos = 0;
    });

    // Check permissions
    final hasPermission = await PermissionManager.hasPhotoPermission();
    if (!hasPermission) {
      final granted = await PermissionManager.requestPhotoPermission();
      if (!granted) {
        if (mounted) {
          setState(() {
            _isScanning = false;
          });
          _showError('Permission denied. Cannot access photos.');
        }
        return;
      }
    }

    try {
      // Get photos from selected album or all photos
      if (_selectedAlbum != null) {
        _allPhotos = await PhotoService.getPhotosFromAlbum(_selectedAlbum!);
      } else {
        _allPhotos = await PhotoService.getAllPhotos();
      }
      _totalPhotos = _allPhotos.length;

      if (_allPhotos.isEmpty) {
        if (mounted) {
          setState(() {
            _isScanning = false;
            _hasScanned = true;
          });
        }
        return;
      }

      // Find duplicates with user-selected threshold
      final duplicates = await DuplicateService.findDuplicates(
        _allPhotos,
        similarityThreshold: _similarityThreshold,
        onProgress: (current, total) {
          if (mounted) {
            setState(() {
              _currentProgress = current;
              _totalPhotos = total;
            });
          }
        },
      );

      if (mounted) {
        setState(() {
          _duplicateGroups = duplicates;
          _isScanning = false;
          _hasScanned = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
        _showError('Error scanning photos: $e');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Duplicate Finder'),
        actions: [
          if (_hasScanned && _duplicateGroups.isNotEmpty)
            TextButton.icon(
              onPressed: _showDeleteAllDialog,
              icon: const Icon(Icons.delete_sweep, color: AppColors.error),
              label: const Text(
                'Clean All',
                style: TextStyle(color: AppColors.error),
              ),
            ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: _hasScanned
          ? FloatingActionButton.extended(
              onPressed: () {
                setState(() {
                  _hasScanned = false;
                });
                _showScanOptions();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Rescan'),
            )
          : null,
    );
  }

  Widget _buildBody() {
    if (_isScanning) {
      return _buildScanningView();
    }

    if (!_hasScanned) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_duplicateGroups.isEmpty) {
      return _buildNoDuplicatesView();
    }

    return _buildDuplicatesListView();
  }

  Widget _buildScanningView() {
    final progress = _totalPhotos > 0 ? _currentProgress / _totalPhotos : 0.0;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.search,
              size: 80,
              color: AppColors.primary,
            ),
            const SizedBox(height: 32),
            const Text(
              'Scanning for Duplicates...',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Analyzing $_currentProgress of $_totalPhotos photos',
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 32),
            LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.surfaceLight,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
            const SizedBox(height: 8),
            Text(
              '${(progress * 100).toStringAsFixed(0)}%',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoDuplicatesView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.check_circle_outline,
            size: 80,
            color: AppColors.success,
          ),
          const SizedBox(height: 24),
          const Text(
            'No Duplicates Found!',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Scanned $_totalPhotos photos',
            style: const TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Back to Gallery'),
          ),
        ],
      ),
    );
  }

  Widget _buildDuplicatesListView() {
    final totalDuplicates = _duplicateGroups.fold<int>(
      0,
      (sum, group) => sum + group.count - 1, // -1 because we keep one
    );

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Found ${_duplicateGroups.length} groups with $totalDuplicates duplicates',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const Text(
                      'Review and keep the best version',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _duplicateGroups.length,
            itemBuilder: (context, index) {
              return DuplicateGroupCard(
                group: _duplicateGroups[index],
                allPhotos: _allPhotos,
                onDeleted: () {
                  _startScan(); // Rescan after deletion
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showDeleteAllDialog() {
    final totalDuplicates = _duplicateGroups.fold<int>(
      0,
      (sum, group) => sum + group.count - 1,
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete All Duplicates?'),
          content: Text(
            'This will automatically keep the first photo from each group and delete $totalDuplicates duplicates.\n\nThis action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _deleteAllDuplicates();
              },
              style: TextButton.styleFrom(
                foregroundColor: AppColors.error,
              ),
              child: const Text('Delete All'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteAllDuplicates() async {
    // Collect all photos to delete (keep first from each group)
    List<AssetEntity> photosToDelete = [];

    for (final group in _duplicateGroups) {
      for (int i = 1; i < group.photoIds.length; i++) {
        final photo = await DuplicateService.getPhotoById(
          group.photoIds[i],
          _allPhotos,
        );
        if (photo != null) {
          photosToDelete.add(photo);
        }
      }
    }

    if (photosToDelete.isEmpty) return;

    final success = await DuplicateService.deletePhotos(photosToDelete);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted ${photosToDelete.length} duplicates'),
            backgroundColor: AppColors.success,
          ),
        );
        _startScan();
      } else {
        _showError('Failed to delete duplicates');
      }
    }
  }
}
