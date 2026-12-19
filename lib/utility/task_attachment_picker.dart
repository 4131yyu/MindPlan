import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:super_drag_and_drop/super_drag_and_drop.dart';

import 'image_picker_helper.dart';
import 'notification.dart';
import 'task_data.dart';
import 'themed_surface.dart';

class TaskAttachmentPicker extends StatefulWidget {
  static const maxImages = maxTaskImageCount;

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
    return showGalleryPreview(
      context,
      [bytes],
      initialIndex: 0,
      positionLabel: position == null ? null : 'Gambar $position',
    );
  }

  static Future<void> showGalleryPreview(
    BuildContext context,
    List<Uint8List> images, {
    int initialIndex = 0,
    String? positionLabel,
  }) {
    if (images.isEmpty) return Future<void>.value();
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder:
          (dialogContext) => _TaskImageGalleryPreview(
            images: images,
            initialIndex: initialIndex,
            positionLabel: positionLabel,
          ),
    );
  }

  @override
  State<TaskAttachmentPicker> createState() => _TaskAttachmentPickerState();
}

class _TaskAttachmentPickerState extends State<TaskAttachmentPicker> {
  static const _imageFormats = <FileFormat>[
    Formats.png,
    Formats.jpeg,
    Formats.webp,
    Formats.heic,
  ];

  final ScrollController _carouselController = ScrollController();
  bool _isDropHovered = false;
  int _pendingDropCount = 0;

  @override
  void dispose() {
    _carouselController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final remaining = TaskAttachmentPicker.maxImages - widget.images.length;
    if (remaining <= 0) return;
    final source = await ImagePickerHelper.chooseSource(context);
    if (source == null || !mounted) return;
    try {
      final picker = ImagePicker();
      late final List<XFile> picked;
      if (source == ImageSource.gallery) {
        picked = await picker.pickMultiImage(
          maxWidth: 1080,
          imageQuality: 70,
          limit: remaining,
        );
      } else {
        final image = await picker.pickImage(
          source: ImageSource.camera,
          maxWidth: 1080,
          imageQuality: 70,
        );
        picked = [if (image != null) image];
      }
      if (!mounted || picked.isEmpty) return;
      final bytes = <Uint8List>[];
      for (final file in picked.take(remaining)) {
        bytes.add(await file.readAsBytes());
      }
      if (!mounted || bytes.isEmpty) return;
      widget.onChanged([...widget.images, ...bytes].take(5).toList());
    } catch (error) {
      if (!mounted) return;
      NotificationHelper.showError(
        context: context,
        message: 'Gambar gagal ditambahkan. Coba pilih ulang.',
      );
      debugPrint('Gagal memilih lampiran tugas: $error');
    }
  }

  Future<void> _replaceImage(int index) async {
    final picked = await ImagePickerHelper.pickImage(
      context,
      maxWidth: 1080,
      imageQuality: 70,
    );
    if (!mounted || picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    final next = [...widget.images]..[index] = bytes;
    widget.onChanged(next);
  }

  bool _canAcceptDrop(DropOverEvent event) {
    final remaining =
        TaskAttachmentPicker.maxImages -
        widget.images.length -
        _pendingDropCount;
    if (remaining <= 0) return false;
    return event.session.items.any(
      (item) => _imageFormats.any((format) => item.canProvide(format)),
    );
  }

  Future<void> _performDrop(PerformDropEvent event) async {
    var remaining =
        TaskAttachmentPicker.maxImages -
        widget.images.length -
        _pendingDropCount;
    final reads = <Future<Uint8List?>>[];
    for (final item in event.session.items) {
      if (remaining <= 0) break;
      final reader = item.dataReader;
      if (reader == null) continue;
      FileFormat? acceptedFormat;
      for (final format in _imageFormats) {
        if (reader.canProvide(format)) {
          acceptedFormat = format;
          break;
        }
      }
      if (acceptedFormat == null) continue;
      _pendingDropCount++;
      remaining--;
      final completer = Completer<Uint8List?>();
      reads.add(completer.future);
      reader.getFile(
        acceptedFormat,
        (file) {
          unawaited(
            file.readAll().then<void>(
              (bytes) {
                if (!completer.isCompleted) completer.complete(bytes);
              },
              onError: (Object error) {
                debugPrint('Gagal membaca gambar hasil drop: $error');
                if (!completer.isCompleted) completer.complete(null);
              },
            ),
          );
        },
        onError: (error) {
          debugPrint('Gagal membaca gambar yang di-drop: $error');
          if (!completer.isCompleted) completer.complete(null);
        },
      );
    }
    try {
      final results = await Future.wait(reads);
      final droppedImages = results.whereType<Uint8List>().toList();
      if (droppedImages.length != reads.length) {
        if (mounted) {
          NotificationHelper.showError(
            context: context,
            message:
                'Sebagian gambar gagal dibaca. Tidak ada gambar yang ditambahkan; coba pilih ulang.',
          );
        }
        return;
      }
      if (!mounted || droppedImages.isEmpty) return;
      widget.onChanged(
        [
          ...widget.images,
          ...droppedImages,
        ].take(TaskAttachmentPicker.maxImages).toList(),
      );
    } finally {
      _pendingDropCount -= reads.length;
      if (_pendingDropCount < 0) _pendingDropCount = 0;
    }
  }

  void _scrollCarousel(double offset) {
    if (!_carouselController.hasClients) return;
    _carouselController.animateTo(
      (_carouselController.offset + offset).clamp(
        0,
        _carouselController.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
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
                '${images.length}/${TaskAttachmentPicker.maxImages}',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Pilih hingga lima gambar, ketuk untuk memperbesar, atau seret gambar ke area tambah.',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 144,
            child: DropRegion(
              formats: _imageFormats,
              hitTestBehavior: HitTestBehavior.opaque,
              onDropOver:
                  (event) =>
                      _canAcceptDrop(event)
                          ? DropOperation.copy
                          : DropOperation.none,
              onDropEnter: (_) => setState(() => _isDropHovered = true),
              onDropLeave: (_) => setState(() => _isDropHovered = false),
              onDropEnded: (_) => setState(() => _isDropHovered = false),
              onPerformDrop: _performDrop,
              child:
                  images.isEmpty
                      ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: SizedBox(
                          width: double.infinity,
                          height: double.infinity,
                          child: _addImageZone(context, scheme, expanded: true),
                        ),
                      )
                      : Row(
                        children: [
                          _carouselArrow(
                            context,
                            icon: Icons.chevron_left_rounded,
                            tooltip: 'Gambar sebelumnya',
                            onPressed: () => _scrollCarousel(-150),
                          ),
                          Expanded(
                            child: ListView.builder(
                              controller: _carouselController,
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              itemCount:
                                  images.length +
                                  (images.length <
                                          TaskAttachmentPicker.maxImages
                                      ? 1
                                      : 0),
                              itemBuilder:
                                  (context, index) =>
                                      index < images.length
                                          ? _imageThumbnail(
                                            context,
                                            images[index],
                                            index,
                                            scheme,
                                          )
                                          : _addImageZone(context, scheme),
                            ),
                          ),
                          _carouselArrow(
                            context,
                            icon: Icons.chevron_right_rounded,
                            tooltip: 'Gambar berikutnya',
                            onPressed: () => _scrollCarousel(150),
                          ),
                        ],
                      ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _carouselArrow(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 30,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        style: IconButton.styleFrom(
          foregroundColor: scheme.primary,
          backgroundColor: scheme.primary.withValues(alpha: .08),
        ),
        icon: Icon(icon, size: 22),
      ),
    );
  }

  Widget _imageThumbnail(
    BuildContext context,
    Uint8List bytes,
    int index,
    ColorScheme scheme,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SizedBox(
        width: 132,
        height: 132,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Material(
                color: scheme.surfaceContainerHighest,
                child: InkWell(
                  onTap:
                      () => TaskAttachmentPicker.showPreview(
                        context,
                        bytes,
                        position: index + 1,
                      ),
                  child: TaskAttachmentPicker.image(
                    bytes,
                    width: 132,
                    height: 132,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _thumbnailAction(
                      icon: Icons.swap_horiz_rounded,
                      tooltip: 'Ganti gambar',
                      onPressed: () => _replaceImage(index),
                    ),
                    const SizedBox(width: 4),
                    _thumbnailAction(
                      icon: Icons.delete_outline_rounded,
                      tooltip: 'Hapus gambar',
                      onPressed: () => _removeImage(index),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 6,
                bottom: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    child: Text(
                      '${index + 1}/${widget.images.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumbnailAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: 28,
      height: 28,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          backgroundColor: Colors.black.withValues(alpha: .58),
          foregroundColor: Colors.white,
          minimumSize: const Size(28, 28),
          maximumSize: const Size(28, 28),
        ),
        icon: Icon(icon, size: 16),
      ),
    );
  }

  Widget _addImageZone(
    BuildContext context,
    ColorScheme scheme, {
    bool expanded = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(right: expanded ? 0 : 8),
      child: SizedBox(
        width: expanded ? double.infinity : 132,
        height: 132,
        child: CustomPaint(
          foregroundPainter: _DashedBorderPainter(
            color: _isDropHovered ? scheme.primary : scheme.outlineVariant,
            radius: 12,
          ),
          child: Material(
            color:
                _isDropHovered
                    ? scheme.primary.withValues(alpha: .1)
                    : scheme.surfaceContainerHighest.withValues(alpha: .55),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _pickImages,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _isDropHovered
                        ? Icons.file_download_done_rounded
                        : Icons.add_photo_alternate_outlined,
                    size: 30,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _isDropHovered ? 'Lepaskan gambar' : 'Tambah gambar',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Kamera atau Galeri',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _removeImage(int index) {
    final next = [...widget.images]..removeAt(index);
    widget.onChanged(next);
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path =
        Path()..addRRect(
          RRect.fromRectAndRadius(rect.deflate(1), Radius.circular(radius)),
        );
    final paint =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 6).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

class _TaskImageGalleryPreview extends StatefulWidget {
  const _TaskImageGalleryPreview({
    required this.images,
    required this.initialIndex,
    this.positionLabel,
  });

  final List<Uint8List> images;
  final int initialIndex;
  final String? positionLabel;

  @override
  State<_TaskImageGalleryPreview> createState() =>
      _TaskImageGalleryPreviewState();
}

class _TaskImageGalleryPreviewState extends State<_TaskImageGalleryPreview> {
  late final PageController _pageController;
  late int _currentIndex;
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.images.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
    backgroundColor: Colors.black,
    child: Stack(
      children: [
        PageView.builder(
          controller: _pageController,
          physics:
              _isZoomed
                  ? const NeverScrollableScrollPhysics()
                  : const PageScrollPhysics(),
          itemCount: widget.images.length,
          onPageChanged:
              (index) => setState(() {
                _currentIndex = index;
                _isZoomed = false;
              }),
          itemBuilder:
              (context, index) => _ZoomableTaskImage(
                key: ValueKey(index),
                bytes: widget.images[index],
                onZoomChanged: (zoomed) {
                  if (_currentIndex == index &&
                      _isZoomed != zoomed &&
                      mounted) {
                    setState(() => _isZoomed = zoomed);
                  }
                },
              ),
        ),
        SafeArea(
          child: Row(
            children: [
              IconButton(
                tooltip: 'Tutup',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
              const Spacer(),
              Text(
                widget.positionLabel ??
                    '${_currentIndex + 1}/${widget.images.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 16),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ZoomableTaskImage extends StatefulWidget {
  const _ZoomableTaskImage({
    super.key,
    required this.bytes,
    required this.onZoomChanged,
  });

  final Uint8List bytes;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomableTaskImage> createState() => _ZoomableTaskImageState();
}

class _ZoomableTaskImageState extends State<_ZoomableTaskImage>
    with SingleTickerProviderStateMixin {
  final TransformationController _transformationController =
      TransformationController();
  late final AnimationController _resetController;
  late final CurvedAnimation _resetCurve;
  Animation<Matrix4>? _resetAnimation;
  Size? _naturalSize;
  Size? _configuredViewport;
  Size? _fitSize;
  Matrix4? _fitTransform;
  double _maxScale = 2;
  bool _zoomed = false;
  bool _decodeFailed = false;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    )..addListener(_applyResetAnimation);
    _resetCurve = CurvedAnimation(
      parent: _resetController,
      curve: Curves.easeOutCubic,
    );
    unawaited(_readNaturalSize());
  }

  Future<void> _readNaturalSize() async {
    ui.Codec? codec;
    try {
      codec = await ui.instantiateImageCodec(widget.bytes);
      final frame = await codec.getNextFrame();
      final size = Size(
        frame.image.width.toDouble(),
        frame.image.height.toDouble(),
      );
      frame.image.dispose();
      if (!mounted) return;
      setState(() => _naturalSize = size);
    } catch (error) {
      debugPrint('Gagal membaca ukuran asli lampiran: $error');
      if (mounted) setState(() => _decodeFailed = true);
    } finally {
      codec?.dispose();
    }
  }

  void _configureFit(Size viewport, Size natural) {
    if (_configuredViewport == viewport) return;
    _configuredViewport = viewport;
    final fitScale = math.min(
      1.0,
      math.min(
        viewport.width / natural.width,
        viewport.height / natural.height,
      ),
    );
    final fitSize = Size(natural.width * fitScale, natural.height * fitScale);
    _fitSize = fitSize;
    _maxScale = math.max(
      2.0,
      math.max(natural.width / fitSize.width, natural.height / fitSize.height),
    );
    _fitTransform =
        Matrix4.identity()..translateByDouble(
          (viewport.width - fitSize.width) / 2,
          (viewport.height - fitSize.height) / 2,
          0,
          1,
        );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _fitTransform == null) return;
      _transformationController.value = _fitTransform!.clone();
      _setZoomed(false);
    });
  }

  void _handleInteraction() {
    final scale = _transformationController.value.getMaxScaleOnAxis();
    _setZoomed(scale > 1.015);
  }

  void _setZoomed(bool value) {
    if (_zoomed == value) return;
    _zoomed = value;
    widget.onZoomChanged(value);
  }

  void _animateReset() {
    final target = _fitTransform;
    if (target == null) return;
    _resetController.stop();
    _resetAnimation = Matrix4Tween(
      begin: _transformationController.value.clone(),
      end: target.clone(),
    ).animate(_resetCurve);
    _resetController.forward(from: 0);
  }

  void _applyResetAnimation() {
    final animation = _resetAnimation;
    if (animation == null) return;
    _transformationController.value = animation.value;
    _handleInteraction();
  }

  @override
  void dispose() {
    _resetCurve.dispose();
    _resetController
      ..removeListener(_applyResetAnimation)
      ..dispose();
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final natural = _naturalSize;
    if (natural == null) {
      return Center(
        child:
            _decodeFailed
                ? const Text(
                  'Gambar tidak dapat dibuka.',
                  style: TextStyle(color: Colors.white),
                )
                : const CircularProgressIndicator(),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(constraints.maxWidth, constraints.maxHeight);
        _configureFit(viewport, natural);
        return Center(
          child: GestureDetector(
            onDoubleTap: _animateReset,
            child: InteractiveViewer(
              transformationController: _transformationController,
              constrained: false,
              alignment: Alignment.topLeft,
              panEnabled: _zoomed,
              boundaryMargin: EdgeInsets.symmetric(
                horizontal: viewport.width,
                vertical: viewport.height,
              ),
              minScale: 1,
              maxScale: _maxScale,
              onInteractionStart: (_) => _resetController.stop(),
              onInteractionUpdate: (_) => _handleInteraction(),
              onInteractionEnd: (_) => _handleInteraction(),
              child: SizedBox(
                width: _fitSize!.width,
                height: _fitSize!.height,
                child: Image.memory(
                  widget.bytes,
                  width: _fitSize!.width,
                  height: _fitSize!.height,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
