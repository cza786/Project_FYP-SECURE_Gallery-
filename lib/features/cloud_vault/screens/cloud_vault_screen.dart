import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:secure_gallery/core/constants/colors.dart';
import 'package:secure_gallery/features/cloud_vault/services/cloud_auth_service.dart';
import 'package:secure_gallery/features/cloud_vault/services/cloud_vault_service.dart';
import 'package:secure_gallery/features/cloud_vault/widgets/encryption_process_dialog.dart';
import 'package:secure_gallery/features/cloud_vault/widgets/vault_info_dialog.dart';

class CloudVaultScreen extends StatefulWidget {
  final String masterPassword;

  const CloudVaultScreen({
    super.key,
    required this.masterPassword,
  });

  @override
  State<CloudVaultScreen> createState() => _CloudVaultScreenState();
}

class _CloudVaultScreenState extends State<CloudVaultScreen> {
  final _cloudVaultService = CloudVaultService();
  final _authService = CloudAuthService();
  
  bool _isUploading = false;
  double _uploadProgress = 0.0;

  // Integrated Encryption Process Dialog
  Future<bool> _showEncryptionProcess(String operation) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => EncryptionProcessDialog(
        title: operation,
        masterPassword: widget.masterPassword,
        authService: _authService,
      ),
    ) ?? false;
  }

  Future<void> _uploadFile() async {
    // Transparency Step: Full Visualization
    final proceed = await _showEncryptionProcess('Upload');
    if (!proceed) return;

    setState(() {
      _isUploading = true;
      _uploadProgress = 0.0;
    });

    try {
      // Use file_picker for cross-platform file selection
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        // User canceled file selection
        setState(() {
          _isUploading = false;
          _uploadProgress = 0.0;
        });
        return;
      }


      final pickedFile = result.files.first;
      File? file;

      // Handle web vs mobile differently
      if (pickedFile.bytes != null) {
        // Web platform - create file from bytes
        final tempBytes = pickedFile.bytes!;
        final tempDir = await getTemporaryDirectory();
        file = File('${tempDir.path}/${pickedFile.name}');
        await file.writeAsBytes(tempBytes);
      } else if (pickedFile.path != null) {
        // Mobile platform - use path directly
        file = File(pickedFile.path!);
      }

      if (file == null) throw Exception('Failed to load file');

      // Upload with encryption
      await _cloudVaultService.uploadFile(
        file: file,
        masterPassword: widget.masterPassword,
        onProgress: (progress) {
          setState(() => _uploadProgress = progress);
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File uploaded successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload failed: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _uploadProgress = 0.0;
        });
      }
    }
  }

  Future<void> _deleteFile(String fileId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete File'),
        content: const Text('Are you sure you want to delete this file from cloud?'),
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

    if (confirm != true) return;

    try {
      await _cloudVaultService.deleteFile(fileId);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File deleted'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delete failed: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _signOut() async {
    await _authService.signOut();
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cloud Vault'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => const VaultInfoDialog(),
              );
            },
            tooltip: 'System Architecture',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
            tooltip: 'Sign Out',
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isUploading)
            LinearProgressIndicator(
              value: _uploadProgress,
              backgroundColor: AppColors.surfaceLight,
            ),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _cloudVaultService.getUserFiles(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                final files = snapshot.data ?? [];

                if (files.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.cloud_off,
                          size: 80,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No files in cloud',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _uploadFile,
                          child: const Text('Upload Your First File'),
                        ),
                      ],
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: files.length,
                  itemBuilder: (context, index) {
                    final file = files[index];
                    return _buildFileCard(file);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isUploading ? null : _uploadFile,
        backgroundColor: _isUploading ? Colors.grey : AppColors.primary,
        child: const Icon(Icons.cloud_upload),
      ),
    );
  }

  Widget _buildFileCard(Map<String, dynamic> file) {
    final fileName = file['file_name'] as String;
    final fileSize = file['file_size'] as int;
    final fileId = file['id'] as String;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          // Download and view file
          _downloadAndViewFile(fileId);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                color: AppColors.surfaceLight,
                child: Icon(
                  Icons.image,
                  size: 64,
                  color: AppColors.primary.withOpacity(0.5),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatFileSize(fileSize),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            ButtonBar(
              alignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(Icons.download, size: 20),
                  onPressed: () => _downloadAndViewFile(fileId),
                  tooltip: 'Download',
                ),
                IconButton(
                  icon: const Icon(Icons.delete, size: 20),
                  onPressed: () => _deleteFile(fileId),
                  tooltip: 'Delete',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _downloadAndViewFile(String fileId) async {
    // Transparency Step: Full Visualization
    final proceed = await _showEncryptionProcess('Download');
    if (!proceed) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      final file = await _cloudVaultService.downloadFile(
        fileId: fileId,
        masterPassword: widget.masterPassword,
      );

      if (!mounted) return;
      Navigator.pop(context); // Dismiss loading

      // Show file (you can integrate with PhotoViewer here)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Downloaded: ${file.path}'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Dismiss loading
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Download failed: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
