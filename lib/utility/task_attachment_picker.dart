import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'image_picker_helper.dart';
import 'themed_surface.dart';

class TaskAttachmentPicker extends StatefulWidget {
  final List<Uint8List> images;
  final ValueChanged<List<Uint8List>> onChanged;

  const TaskAttachmentPicker({
    super.key,
    required this.images,
    required this.onChanged,
  });

  static Widget image(
    Uint8List bytes, {
    required BoxFit fit,
    double? width,
    double? height,
  }) {
    // Attachments are stored as bytes, so memory rendering works on Web and
    // native platforms without relying on a platform-specific file path.
    if (kIsWeb) {
      return Image.memory(
        bytes,
        fit: fit,
        width: width,
        height: height,
        gaplessPlayback: true,
      );
    }
    return Image.memory(
      bytes,
      fit: fit,
      width: width,
      height: height,
      cacheWidth: 1080,
    );
  }

  static Future<void> showPreview(
    BuildContext context,
    Uint8List bytes, {
    int? position,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder:
          (dialogContext) => Dialog.fullscreen(
            backgroundColor: Colors.black,
            child: Stack(
              children: [
                Center(
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 5,
                    child: image(bytes, fit: BoxFit.contain),
                  ),
                ),
                SafeArea(
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Tutup',
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                      if (position != null)
                        Text(
                          'Gambar $position',
                          style: const TextStyle(color: Colors.white),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
    );
  }

  @override
  State<TaskAttachmentPicker> createState() => _TaskAttachmentPickerState();
}

class _TaskAttachmentPickerState extends State<TaskAttachmentPicker> {
  Future<void> _pick(BuildContext context) async {
    final remaining = 3 - widget.images.length;
    if (remaining <= 0) return;
    final picked = await ImagePickerHelper.pickImage(
      context,
      maxWidth: 1080,
      imageQuality: 70,
    );
    if (!context.mounted || picked == null) return;
    final selected = await picked.readAsBytes();
    if (context.mounted) widget.onChanged([...widget.images, selected]);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final images = widget.images;
    return ThemedCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.photo_library_outlined, color: scheme.primary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Lampiran gambar',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                '${images.length}/3',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Pilih maksimal tiga gambar. Ketuk untuk melihat detail; ganti atau hapus tiap gambar.',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          if (images.isNotEmpty) ...[
            for (var index = 0; index < images.length; index++) ...[
              if (index > 0) const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: double.infinity,
                  height: 220,
                  decoration: BoxDecoration(
                    border: Border.all(color: scheme.outlineVariant),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Material(
                    color: scheme.surfaceContainerHighest,
                    child: InkWell(
                      onTap: () => TaskAttachmentPicker.showPreview(
                        context,
                        images[index],
                        position: index + 1,
                      ),
                      child: TaskAttachmentPicker.image(
                        images[index],
                        width: double.infinity,
                        height: 220,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _replaceImage(context, index),
                    icon: const Icon(Icons.swap_horiz_rounded),
                    label: const Text('Ganti Gambar'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _removeImage(index),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Hapus Gambar'),
                  ),
                ],
              ),
            ],
            if (images.isNotEmpty) const SizedBox(height: 8),
          ],
          if (images.length < 3)
            OutlinedButton.icon(
              onPressed: () => _pick(context),
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(images.isEmpty ? 'Pilih gambar' : 'Tambah gambar'),
            ),
        ],
      ),
    );
  }

  void _removeImage(int index) {
    final next = [...widget.images]..removeAt(index);
    widget.onChanged(next);
  }

  Future<void> _replaceImage(BuildContext context, int index) async {
    final picked = await ImagePickerHelper.pickImage(
      context,
      maxWidth: 1080,
      imageQuality: 70,
    );
    if (!context.mounted || picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!context.mounted) return;
    final next = [...widget.images]..[index] = bytes;
    widget.onChanged(next);
  }
}

