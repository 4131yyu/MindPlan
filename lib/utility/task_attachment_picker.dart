import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _pick(BuildContext context) async {
    final remaining = 3 - widget.images.length;
    if (remaining <= 0) return;
    final picked = await ImagePicker().pickMultiImage(
      maxWidth: 1080,
      imageQuality: 70,
    );
    if (!context.mounted || picked.isEmpty) return;
    final selected = <Uint8List>[];
    for (final image in picked.take(remaining)) {
      selected.add(await image.readAsBytes());
    }
    if (context.mounted) {
      widget.onChanged([...widget.images, ...selected]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final images = widget.images;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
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
            'Pilih maksimal tiga gambar. Ketuk untuk melihat atau hapus dengan tombol X.',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          if (images.isNotEmpty) ...[
            SizedBox(
              height: 168,
              child: PageView.builder(
                controller: _pageController,
                itemCount: images.length,
                onPageChanged: (page) => setState(() => _currentPage = page),
                itemBuilder:
                    (context, index) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Material(
                              color: scheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap:
                                    () => TaskAttachmentPicker.showPreview(
                                      context,
                                      images[index],
                                      position: index + 1,
                                    ),
                                child: TaskAttachmentPicker.image(
                                  images[index],
                                  width: double.infinity,
                                  height: 168,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Material(
                              color: Colors.black54,
                              shape: const CircleBorder(),
                              child: IconButton(
                                tooltip: 'Hapus gambar ${index + 1}',
                                onPressed: () => _removeImage(index),
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 10,
                            bottom: 10,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                child: Text(
                                  '${index + 1}/${images.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
              ),
            ),
            if (images.length > 1) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var index = 0; index < images.length; index++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: _currentPage == index ? 18 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color:
                            _currentPage == index
                                ? scheme.primary
                                : scheme.outlineVariant,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 9),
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
    final nextPage =
        next.isEmpty ? 0 : _currentPage.clamp(0, next.length - 1).toInt();
    setState(() => _currentPage = nextPage);
    widget.onChanged(next);
    if (next.isNotEmpty && _pageController.hasClients) {
      _pageController.jumpToPage(nextPage);
    }
  }
}
