import 'package:flutter/material.dart';
import 'package:secure_gallery/models/face_group.dart';
import 'package:secure_gallery/core/constants/colors.dart';

class FaceGroupCard extends StatelessWidget {
  final FaceGroup group;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const FaceGroupCard({
    super.key,
    required this.group,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        children: [
          // Circular thumbnail
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceLight,
                border: Border.all(
                  color: AppColors.primary.withOpacity(0.3),
                  width: 2,
                ),
              ),
              child: ClipOval(
                child: group.thumbnail != null
                    ? Image.memory(
                        group.thumbnail!,
                        fit: BoxFit.cover,
                      )
                    : Icon(
                        Icons.person,
                        size: 40,
                        color: Colors.grey[600],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Name
          Text(
            group.name,
            style: Theme.of(context).textTheme.bodyMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          // Face count
          Text(
            '${group.faceCount} ${group.faceCount == 1 ? 'photo' : 'photos'}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey,
                ),
          ),
        ],
      ),
    );
  }
}
