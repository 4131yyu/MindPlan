import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'app_theme.dart';
import 'themed_surface.dart';

class ImagePickerHelper {
  ImagePickerHelper._();

  static Future<ImageSource?> chooseSource(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = AppTheme.uiStyle.value;
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ThemedCard(
            borderRadius: style == AppUiStyle.glassmorphism ? 20 : 16,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(Icons.photo_camera_outlined, color: scheme.primary),
                  title: const Text('Ambil Foto dari Kamera'),
                  onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
                ),
                ListTile(
                  leading: Icon(Icons.photo_library_outlined, color: scheme.primary),
                  title: const Text('Pilih dari Galeri'),
                  onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Future<XFile?> pickImage(
    BuildContext context, {
    double? maxWidth,
    int? imageQuality,
  }) async {
    final source = await chooseSource(context);
    if (source == null || !context.mounted) return null;
    return ImagePicker().pickImage(
      source: source,
      maxWidth: maxWidth,
      imageQuality: imageQuality,
    );
  }
}
