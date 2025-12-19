import 'dart:typed_data';
import 'package:photo_manager/photo_manager.dart';

class PhotoService {
  /// Fetch all photos from device
  static Future<List<AssetEntity>> getAllPhotos() async {
    // Get all photo albums
    final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      onlyAll: true, // Get only "All Photos" album
    );
    
    if (albums.isEmpty) {
      return [];
    }
    
    // Get all photos from the main album
    final AssetPathEntity allPhotos = albums.first;
    final List<AssetEntity> photos = await allPhotos.getAssetListRange(
      start: 0,
      end: await allPhotos.assetCountAsync,
    );
    
    return photos;
  }
  
  /// Get all albums/folders
  static Future<List<AssetPathEntity>> getAllAlbums() async {
    return await PhotoManager.getAssetPathList(
      type: RequestType.image,
      onlyAll: false, // Get all albums
    );
  }
  
  /// Get photos from specific album
  static Future<List<AssetEntity>> getPhotosFromAlbum(AssetPathEntity album) async {
    final int count = await album.assetCountAsync;
    return await album.getAssetListRange(
      start: 0,
      end: count,
    );
  }
  
  /// Get thumbnail for a photo
  static Future<Uint8List?> getThumbnail(AssetEntity asset) async {
    return await asset.thumbnailDataWithSize(
      const ThumbnailSize(200, 200),
      quality: 80,
    );
  }
  
  /// Get full size image data
  static Future<Uint8List?> getFullImage(AssetEntity asset) async {
    return await asset.originBytes;
  }
}
