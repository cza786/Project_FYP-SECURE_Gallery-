import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:secure_gallery/core/constants/colors.dart';

class PhotoGrid extends StatelessWidget {
  final List<AssetEntity> photos;
  final bool isSelectionMode;
  final Set<String> selectedPhotoIds;
  final Function(AssetEntity) onPhotoTap;

  const PhotoGrid({
    super.key,
    required this.photos,
    this.isSelectionMode = false,
    this.selectedPhotoIds = const {},
    required this.onPhotoTap,
  });

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) {
      return const SizedBox.shrink();
    }

    return MasonryGridView.count(
      crossAxisCount: 3,
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      padding: const EdgeInsets.all(4),
      itemCount: photos.length,
      itemBuilder: (context, index) {
        final asset = photos[index];
        final isSelected = selectedPhotoIds.contains(asset.id);
        
        return _PhotoTile(
          asset: asset,
          isSelectionMode: isSelectionMode,
          isSelected: isSelected,
          onTap: () => onPhotoTap(asset),
        );
      },
    );
  }
}

class _PhotoTile extends StatelessWidget {
  final AssetEntity asset;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback onTap;

  const _PhotoTile({
    required this.asset,
    required this.isSelectionMode,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 1.0,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image(
                image: AssetEntityImageProvider(
                  asset,
                  isOriginal: false,
                  thumbnailSize: const ThumbnailSize.square(200),
                ),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Colors.grey[900],
                    child: const Icon(
                      Icons.broken_image,
                      color: Colors.grey,
                    ),
                  );
                },
              ),
            ),
            if (isSelectionMode)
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
              ),
          ],
        ),
      ),
    );
  }
}
