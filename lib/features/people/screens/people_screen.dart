import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:secure_gallery/core/services/photo_service.dart';
import 'package:secure_gallery/core/services/face_detection_service.dart';
import 'package:secure_gallery/core/services/face_clustering_service.dart';
import 'package:secure_gallery/core/constants/colors.dart';
import 'package:secure_gallery/models/face_data.dart';
import 'package:secure_gallery/models/face_group.dart';
import 'package:secure_gallery/features/people/widgets/face_group_card.dart';
import 'package:secure_gallery/features/people/screens/person_detail_screen.dart';

class PeopleScreen extends StatefulWidget {
  const PeopleScreen({super.key});

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  bool _isScanning = false;
  bool _isClassifying = false; // New state for classification phase
  bool _hasScanned = false;
  List<FaceGroup> _faceGroups = [];
  List<FaceData> _allFaces = [];
  int _processedPhotos = 0;
  int _totalPhotos = 0;

  @override
  void initState() {
    super.initState();
    // Don't check scan status - always show empty state initially
  }

  Future<void> _startFaceScan() async {
    // 1. Loading albums first
    final albums = await PhotoService.getAllAlbums();
    
    if (!mounted) return;
    
    // 2. Show Unified Scan Dialog
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false, // User must select or cancel
      builder: (context) {
        String selectedSensitivity = 'balanced';
        
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Start Face Scan'),
              content: Container(
                width: double.maxFinite,
                constraints: const BoxConstraints(maxHeight: 500),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sensitivity Section
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '1. Matching Sensitivity',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: selectedSensitivity,
                              isExpanded: true,
                              isDense: true,
                              items: const [
                                DropdownMenuItem(value: 'very_lenient', child: Text('Very Lenient (50%)')),
                                DropdownMenuItem(value: 'lenient', child: Text('Lenient (60%)')),
                                DropdownMenuItem(value: 'balanced', child: Text('Balanced (65%) - Default')),
                                DropdownMenuItem(value: 'moderate', child: Text('Moderate (70%)')),
                                DropdownMenuItem(value: 'strict', child: Text('Strict (75%)')),
                                DropdownMenuItem(value: 'very_strict', child: Text('Very Strict (80%)')),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setDialogState(() => selectedSensitivity = value);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Folder Section
                    const Text(
                      '2. Select Folder',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: albums.isEmpty 
                          ? const Center(child: Text('No albums found'))
                          : ListView.separated(
                              shrinkWrap: true,
                              itemCount: albums.length,
                              separatorBuilder: (c, i) => const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final album = albums[index];
                                return ListTile(
                                  title: Text(album.name),
                                  trailing: FutureBuilder<int>(
                                    future: album.assetCountAsync,
                                    builder: (context, snapshot) {
                                      return Text(
                                        '${snapshot.data ?? 0}',
                                        style: TextStyle(color: Colors.grey[600]),
                                      );
                                    },
                                  ),
                                  onTap: () {
                                    Navigator.pop(context, {
                                      'album': album,
                                      'sensitivity': selectedSensitivity,
                                    });
                                  },
                                );
                              },
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ],
            );
          }
        );
      },
    );

    if (result == null) return;
    
    final selectedAlbum = result['album'] as AssetPathEntity;
    final sensitivity = result['sensitivity'] as String;

    if (!mounted) return;

    setState(() {
      _isScanning = true;
      _processedPhotos = 0;
      _totalPhotos = 0;
    });

    try {
      // More photos for better results (100 max)
      final albumPhotos = await PhotoService.getPhotosFromAlbum(selectedAlbum);
      final photos = albumPhotos.take(100).toList();
      
      setState(() {
        _totalPhotos = photos.length;
      });

      final allFaces = <FaceData>[];

      // Process ONE photo at a time (faster delays)
      for (int i = 0; i < photos.length; i++) {
        if (!mounted || !_isScanning) break; // Exit loop early

        try {
          final photo = photos[i];
          final faces = await FaceDetectionService.detectFaces(photo);
          allFaces.addAll(faces);
          
          // Update UI with new face count
          setState(() {
            _processedPhotos = i + 1;
            _allFaces = List.from(allFaces); // Update to show count
          });
        } catch (e) {
          print('Error on photo $i: $e');
          setState(() {
            _processedPhotos = i + 1;
          });
        }

        // Shorter delay for speed (100ms instead of 200ms)
        await Future.delayed(const Duration(milliseconds: 100));
      }

      // Check if user stopped early or no faces found
      if (!mounted) return;
      
      if (allFaces.isEmpty) {
        setState(() {
          _isScanning = false;
          _hasScanned = false;
        });
        return;
      }

      // Less strict confidence filter (keep more faces)
      final confidentFaces = allFaces.where((face) {
        final eyeDistRatio = face.embedding[114];
        // More lenient check - only filter obvious bad detections
        final hasValidLandmarks = eyeDistRatio > 0.02 && eyeDistRatio < 0.7;
        
        return hasValidLandmarks;
      }).toList();

      // If we filtered out too many, use all faces
      final facesToGroup = confidentFaces.length > allFaces.length * 0.5 
          ? confidentFaces 
          : allFaces;

      if (facesToGroup.isEmpty) {
        if (mounted) {
          setState(() {
            _isScanning = false;
            _hasScanned = true;
          });
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No faces found. Try different photos.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }

      // Show grouping progress (clear old results first)
      setState(() {
        _isScanning = false;      // Stop showing "Finding..."
        _isClassifying = true;    // Start showing "Classifying..."
        _processedPhotos = _totalPhotos;
        _allFaces = List.from(facesToGroup);
        _faceGroups.clear(); // Clear old groups to prevent flash
      });

      // Longer delay to clearly show "Classifying..." message
      await Future.delayed(const Duration(milliseconds: 800));

      if (!mounted) return;

      // Cluster faces using selected sensitivity
      final threshold = _getSimilarityThreshold(sensitivity);
      final groups = FaceClusteringService.clusterFaces(
        facesToGroup,
        threshold,
      );
      
      print('========================================');
      print('HASH-BASED CLUSTERING: ${groups.length} people found');
      print('Sensitivity: $sensitivity (${(threshold * 100).toStringAsFixed(0)}% threshold)');
      print('========================================');

      // Load thumbnail for each group (one face per group)
      for (final group in groups) {
        if (!mounted) break;
        
        if (group.faceIds.isNotEmpty) {
          try {
            final firstFaceId = group.faceIds.first;
            final faceData = allFaces.firstWhere(
              (f) => f.id == firstFaceId,
              orElse: () => allFaces.first,
            );
            
            final photo = photos.firstWhere(
              (p) => p.id == faceData.photoId,
              orElse: () => photos.first,
            );
            
            final thumbnail = await FaceDetectionService.extractFaceCrop(
              photo,
              faceData.boundingBox,
            );
            
            group.thumbnail = thumbnail;
          } catch (e) {
            print('Thumbnail error: $e');
          }
        }
        
        await Future.delayed(const Duration(milliseconds: 100));
      }

      if (!mounted) return;

      setState(() {
        _allFaces = allFaces;
        _faceGroups = groups;
        _isScanning = false;
        _isClassifying = false;  // Done classifying
        _hasScanned = true;      // Show results
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Found ${_faceGroups.length} people!\n'
              'Note: Group photos appear in each person\'s collection',
            ),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      print('Scan error: $e');
      
      if (mounted) {
        setState(() {
          _isScanning = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Scan failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }



  double _getSimilarityThreshold(String sensitivity) {
    switch (sensitivity) {
      case 'very_lenient':
        return 0.50;
      case 'lenient':
        return 0.60;
      case 'balanced':
        return 0.65;
      case 'moderate':
        return 0.70;
      case 'strict':
        return 0.75;
      case 'very_strict':
        return 0.80;
      default:
        return 0.65; // Default to balanced
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('People'),
        actions: [
          if (_hasScanned && !_isScanning) ...[
            IconButton(
              icon: const Icon(Icons.clear_all),
              onPressed: () {
                setState(() {
                  _hasScanned = false;
                  _faceGroups.clear();
                  _allFaces.clear();
                  _processedPhotos = 0;
                  _totalPhotos = 0;
                });
              },
              tooltip: 'Clear Results',
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                // Directly start scan again
                _startFaceScan();
              },
              tooltip: 'Scan Again',
            ),
          ],
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isScanning || _isClassifying) {
      return _buildScanningProgress();
    }

    if (!_hasScanned) {
      return _buildEmptyState();
    }

    if (_faceGroups.isEmpty) {
      return _buildNoFacesFound();
    }

    return _buildFaceGroups();
  }

  Widget _buildScanningProgress() {
    final progress = _totalPhotos > 0 ? _processedPhotos / _totalPhotos : 0.0;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 80,
              height: 80,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 6,
                backgroundColor: AppColors.surfaceLight,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _isClassifying ? 'Classifying faces...' : 'Finding faces...',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: _isClassifying ? AppColors.primary : null,
                fontWeight: _isClassifying ? FontWeight.bold : null,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$_processedPhotos of $_totalPhotos photos',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Found ${_allFaces.length} faces',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.primary,
                  ),
            ),
            if (_isScanning && !_isClassifying) ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  setState(() {
                    _isScanning = false;
                    _isClassifying = true; // Immediately show classifying state
                  });
                },
                child: const Text('Stop Early & Classify'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.face,
                size: 80,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Find people in photos',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Group photos by the same person\n\n'
              '• Choose a folder\n'
              '• Scans up to 100 photos\n'
              '• Smart filtering for quality',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _startFaceScan,
              icon: const Icon(Icons.search),
              label: const Text('Scan for People'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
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

  Widget _buildNoFacesFound() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 80,
              color: Colors.grey[600],
            ),
            const SizedBox(height: 24),
            Text(
              'No faces found',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Try a different folder',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: _startFaceScan,
              child: const Text('Scan Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFaceGroups() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.8,
      ),
      itemCount: _faceGroups.length,
      itemBuilder: (context, index) {
        final group = _faceGroups[index];
        return FaceGroupCard(
          group: group,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PersonDetailScreen(
                  group: group,
                  allFaces: _allFaces,
                ),
              ),
            );
          },
          onLongPress: () => _showRenameDialog(group),
        );
      },
    );
  }

  Future<void> _showRenameDialog(FaceGroup group) async {
    final controller = TextEditingController(text: group.name);

    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Name this person'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Name',
            hintText: 'Enter name',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty) {
      setState(() {
        group.name = newName;
      });
    }
  }
}
