import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:secure_gallery/models/duplicate_group.dart';
import 'package:secure_gallery/core/services/duplicate_service.dart';
import 'package:secure_gallery/core/constants/colors.dart';

class DuplicateGroupCard extends StatefulWidget {
  final DuplicateGroup group;
  final List<AssetEntity> allPhotos;
  final VoidCallback onDeleted;

  const DuplicateGroupCard({
    super.key,
    required this.group,
    required this.allPhotos,
    required this.onDeleted,
  });

  @override
  State<DuplicateGroupCard> createState() => _DuplicateGroupCardState();
}

class _DuplicateGroupCardState extends State<DuplicateGroupCard> {
  Set<String> selectedIds = {};
  bool _isDeleting = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${widget.group.count} similar photos',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                if (selectedIds.isNotEmpty)
                  TextButton.icon(
                    onPressed: _isDeleting ? null : _deleteSelected,
                    icon: _isDeleting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.delete, color: AppColors.error),
                    label: Text(
                      'Delete ${selectedIds.length}',
                      style: const TextStyle(color: AppColors.error),
                    ),
                  )
                else
                  TextButton(
                    onPressed: _selectAllButFirst,
                    child: const Text('Select All But First'),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: widget.group.photoIds.length,
              itemBuilder: (context, index) {
                return _buildPhotoTile(
                  widget.group.photoIds[index],
                  index == 0, // First photo is recommended to keep
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildPhotoTile(String photoId, bool isRecommended) {
    final isSelected = selectedIds.contains(photoId);

    return FutureBuilder<AssetEntity?>(
      future: DuplicateService.getPhotoById(photoId, widget.allPhotos),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data == null) {
          return Container(
            width: 100,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final photo = snapshot.data!;

        return GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                selectedIds.remove(photoId);
              } else {
                selectedIds.add(photoId);
              }
            });
          },
          child: Container(
            width: 100,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected
                    ? AppColors.error
                    : isRecommended
                        ? AppColors.success
                        : Colors.transparent,
                width: 3,
              ),
            ),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image(
                    image: AssetEntityImageProvider(
                      photo,
                      isOriginal: false,
                      thumbnailSize: const ThumbnailSize.square(200),
                    ),
                    fit: BoxFit.cover,
                    width: 100,
                    height: 120,
                  ),
                ),
                if (isRecommended)
                  Positioned(
                    top: 4,
                    left: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'KEEP',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                if (isSelected)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 4,
                  left: 4,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: FutureBuilder<dynamic>(
                      future: photo.file,
                      builder: (context, fileSnapshot) {
                        if (!fileSnapshot.hasData) {
                          return const Text(
                            '...',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                            ),
                          );
                        }

                        final file = fileSnapshot.data;
                        if (file == null) {
                          return const SizedBox.shrink();
                        }

                        return FutureBuilder<int>(
                          future: file.length(),
                          builder: (context, sizeSnapshot) {
                            final size = sizeSnapshot.data ?? 0;
                            final sizeInMB = (size / 1024 / 1024).toStringAsFixed(1);
                            return Text(
                              '$sizeInMB MB',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _selectAllButFirst() {
    setState(() {
      selectedIds = widget.group.photoIds.skip(1).toSet();
    });
  }

  Future<void> _deleteSelected() async {
    if (selectedIds.isEmpty) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      List<AssetEntity> photosToDelete = [];
      for (final id in selectedIds) {
        final photo = await DuplicateService.getPhotoById(
          id,
          widget.allPhotos,
        );
        if (photo != null) {
          photosToDelete.add(photo);
        }
      }

      final success = await DuplicateService.deletePhotos(photosToDelete);

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Deleted ${photosToDelete.length} photos'),
              backgroundColor: AppColors.success,
            ),
          );
          widget.onDeleted();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to delete photos'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
          selectedIds.clear();
        });
      }
    }
  }
}
