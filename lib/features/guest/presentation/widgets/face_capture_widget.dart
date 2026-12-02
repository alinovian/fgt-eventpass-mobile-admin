import 'dart:io';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/image_compression_service.dart';
import '../../../event/presentation/widgets/event_form_widgets.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:permission_handler/permission_handler.dart';

/// Widget for capturing or selecting guest photo
/// Supports camera, gallery, and file picker with image compression
class FaceCaptureWidget extends StatelessWidget {
  final Function(File?) onImageSelected;
  final File? selectedImage;
  final bool isLoading;
  final String? errorMessage;
  final bool isEditMode;
  final String? initialImageUrl;

  const FaceCaptureWidget({
    super.key,
    required this.onImageSelected,
    this.selectedImage,
    this.isLoading = false,
    this.errorMessage,
    this.isEditMode = false,
    this.initialImageUrl,
  });

  @override
  Widget build(BuildContext context) {
    if (isEditMode) {
      return const SizedBox.shrink();
    }

    // Determine what to show: selected image file > initial network image > placeholder
    Widget content;
    if (selectedImage != null) {
      content = Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.file(
              selectedImage!,
              fit: BoxFit.contain,
              width: double.infinity,
            ),
          ),
          _buildEditIcon(context),
        ],
      );
    } else if (initialImageUrl != null) {
      content = Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              initialImageUrl!,
              fit: BoxFit.contain,
              width: double.infinity,
              errorBuilder: (context, error, stackTrace) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.broken_image, size: 50, color: Colors.grey),
                      Text("Gagal memuat foto"),
                    ],
                  ),
                );
              },
            ),
          ),
          _buildEditIcon(context),
        ],
      );
    } else {
      content = _buildUploadPlaceholder(context);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LabelField('FOTO PESERTA (OPSIONAL)'),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 120, maxHeight: 320),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(12),
            color: Colors.grey.shade50,
          ),
          child: content,
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            errorMessage!,
            style: const TextStyle(color: Colors.red, fontSize: 12),
          ),
        ],
      ],
    );
  }

  Widget _buildEditIcon(BuildContext context) {
    return Positioned(
      top: 8,
      right: 8,
      child: GestureDetector(
        onTap: () => _showImageOptions(context),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.6),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(Icons.edit, color: Colors.white, size: 16),
        ),
      ),
    );
  }

  Widget _buildUploadPlaceholder(BuildContext context) {
    return InkWell(
      onTap: isLoading ? null : () => _showImageOptions(context),
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.camera_alt_outlined,
              size: 40,
              color: Colors.grey.shade600,
            ),
            const SizedBox(height: 12),
            const Text(
              'Upload Foto',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Opsional - Kamera/Galeri',
              style: TextStyle(fontSize: 12, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showImageOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildOptionButton(
                        context,
                        icon: Icons.camera_alt,
                        label: 'Kamera',
                        onTap: () => _pickImage(context, ImageSource.camera),
                      ),
                      _buildOptionButton(
                        context,
                        icon: Icons.photo_library,
                        label: 'Galeri',
                        onTap: () => _pickImageFromGallery(context),
                      ),
                      _buildOptionButton(
                        context,
                        icon: Icons.folder,
                        label: 'File',
                        onTap: () => _pickImageFromFiles(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tips Foto yang Baik:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            fontSize: 13,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '• Pastikan hanya ada 1 wajah dalam foto\n'
                          '• Wajah terlihat jelas dan tidak tertutup\n'
                          '• Mata terbuka dan menghadap kamera\n'
                          '• Pencahayaan yang cukup',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.primary,
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOptionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 80,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: AppColors.primary),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(BuildContext context, ImageSource source) async {
    Navigator.pop(context);

    // Request permissions
    if (source == ImageSource.camera) {
      final cameraPermission = await Permission.camera.request();
      if (cameraPermission != PermissionStatus.granted) {
        _showPermissionDialog(context, 'Kamera');
        return;
      }
    }

    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1024,
        maxHeight: 1024,
        preferredCameraDevice: CameraDevice.rear,
      );

      if (image != null) {
        final File originalFile = File(image.path);

        // Kompres gambar
        final compressionService = ImageCompressionService();
        final compressedFile = await compressionService.compressImage(
          originalFile,
        );

        // Tampilkan informasi ukuran file
        final originalSize = await originalFile.length();
        final compressedSize = await compressedFile.length();

        print(
          '📷 Kamera - Ukuran file asli: ${compressionService.formatFileSize(originalSize)}',
        );
        print(
          '📷 Kamera - Ukuran file setelah kompresi: ${compressionService.formatFileSize(compressedSize)}',
        );

        onImageSelected(compressedFile);
      }
    } catch (e) {
      _showErrorDialog(context, 'Gagal mengambil foto: $e');
    }
  }

  Future<void> _pickImageFromGallery(BuildContext context) async {
    Navigator.pop(context);

    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        final File originalFile = File(result.files.single.path!);

        // Kompres gambar
        final compressionService = ImageCompressionService();
        final compressedFile = await compressionService.compressImage(
          originalFile,
        );

        // Tampilkan informasi ukuran file
        final originalSize = await originalFile.length();
        final compressedSize = await compressedFile.length();

        print(
          '🖼️ Galeri Picker - Ukuran file asli: ${compressionService.formatFileSize(originalSize)}',
        );
        print(
          '🖼️ Galeri Picker - Ukuran file setelah kompresi: ${compressionService.formatFileSize(compressedSize)}',
        );

        onImageSelected(compressedFile);
      }
    } catch (e) {
      _showErrorDialog(context, 'Gagal mengambil dari galeri: $e');
    }
  }

  Future<void> _pickImageFromFiles(BuildContext context) async {
    Navigator.pop(context);

    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        final File originalFile = File(result.files.single.path!);

        // Kompres gambar
        final compressionService = ImageCompressionService();
        final compressedFile = await compressionService.compressImage(
          originalFile,
        );

        // Tampilkan informasi ukuran file
        final originalSize = await originalFile.length();
        final compressedSize = await compressedFile.length();

        print(
          '📁 File Picker - Ukuran file asli: ${compressionService.formatFileSize(originalSize)}',
        );
        print(
          '📁 File Picker - Ukuran file setelah kompresi: ${compressionService.formatFileSize(compressedSize)}',
        );

        onImageSelected(compressedFile);
      }
    } catch (e) {
      _showErrorDialog(context, 'Gagal memilih file: $e');
    }
  }

  void _showPermissionDialog(BuildContext context, String permissionName) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Izin $permissionName Diperlukan'),
          content: Text(
            'Aplikasi memerlukan izin $permissionName untuk mengambil foto. '
            'Silakan berikan izin di pengaturan aplikasi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                openAppSettings();
              },
              child: const Text('Pengaturan'),
            ),
          ],
        );
      },
    );
  }

  void _showErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Error'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }
}
