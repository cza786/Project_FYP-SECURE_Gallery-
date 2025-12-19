import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:secure_gallery/core/services/photo_service.dart';
import 'package:secure_gallery/models/face_group.dart';
import 'package:secure_gallery/models/face_data.dart';
import 'package:secure_gallery/core/constants/colors.dart';
import 'package:secure_gallery/features/photos/screens/photo_viewer_screen.dart';

class PersonDetailScreen extends StatefulWidget {
  final FaceGroup group;
  final List<FaceData> allFaces;

  const PersonDetailScreen({
    super.key,
    required this.group,
    required this.allFaces,
  });

  @override
  State<PersonDetailScreen> createState() => _PersonDetailScreenState();
}

class _PersonDetailScreenState extends State<PersonDetailScreen> {
  List<AssetEntity> _photos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    // Get unique photo IDs for this person
    final photoIds = widget.allFaces
        .where((face) => widget.group.faceIds.contains(face.id))
        .map((face) => face.photoId)
        .toSet()
        .toList();

    // Load photos
    final allPhotos = await PhotoService.getAllPhotos();
    final personPhotos = allPhotos.where((p) => photoIds.contains(p.id)).toList();

    setState(() {
      _photos = personPhotos;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.group.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _renamePerson,
            tooltip: 'Rename',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildPhotoGrid(),
    );
  }

  Widget _buildPhotoGrid() {
    if (_photos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_library, size: 64, color: Colors.grey[600]),
            const SizedBox(height: 16),
            Text(
              'No photos found',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: _photos.length,
      itemBuilder: (context, index) {
        final photo = _photos[index];
        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PhotoViewerScreen(
                  asset: photo,
                  allPhotos: _photos,
                  initialIndex: index,
                ),
              ),
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image(
              image: AssetEntityImageProvider(
                photo,
                isOriginal: false,
                thumbnailSize: const ThumbnailSize.square(200),
              ),
              fit: BoxFit.cover,
            ),
          ),
        );
      },
    );
  }

  Future<void> _renamePerson() async {
    final controller = TextEditingController(text: widget.group.name);

    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename Person'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Name',
            hintText: 'Enter person\'s name',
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
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty) {
      setState(() {
        widget.group.name = newName;
      });
    }
  }
}
