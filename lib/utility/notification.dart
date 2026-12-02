import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

// Enum untuk tipe notifikasi
enum NotificationType { success, error, warning, info }

// Custom Notification Widget
class CustomNotification {
  static OverlayEntry? _activeEntry;

  static void show({
    required BuildContext context,
    required String message,
    required NotificationType type,
    Duration duration = const Duration(seconds: 3),
    String? title,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final overlay = Overlay.of(context);
    if (_activeEntry?.mounted ?? false) _activeEntry!.remove();
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder:
          (context) => CustomNotificationWidget(
            message: message,
            type: type,
            title: title,
            actionLabel: actionLabel,
            onAction: onAction,
            onDismiss: () async {
              if (overlayEntry.mounted) {
                // Tunggu animasi selesai sebelum remove
                await Future.delayed(const Duration(milliseconds: 400));
                if (overlayEntry.mounted) {
                  overlayEntry.remove();
                }
                if (identical(_activeEntry, overlayEntry)) _activeEntry = null;
              }
            },
          ),
    );

    overlay.insert(overlayEntry);
    _activeEntry = overlayEntry;

    // Auto remove after duration
    Future.delayed(duration, () async {
      if (overlayEntry.mounted) {
        // Tunggu animasi selesai sebelum remove
        await Future.delayed(const Duration(milliseconds: 400));
        if (overlayEntry.mounted) {
          overlayEntry.remove();
        }
        if (identical(_activeEntry, overlayEntry)) _activeEntry = null;
      }
    });
  }
}

class CustomNotificationWidget extends StatefulWidget {
  final String message;
  final NotificationType type;
  final String? title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDismiss;

  const CustomNotificationWidget({
    super.key,
    required this.message,
    required this.type,
    this.title,
    this.actionLabel,
    this.onAction,
    required this.onDismiss,
  });

  @override
  State<CustomNotificationWidget> createState() =>
      _CustomNotificationWidgetState();
}

class _CustomNotificationWidgetState extends State<CustomNotificationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _slideAnimation = Tween<double>(
      begin: -1.0,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.bounceOut));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Method untuk animasi dismiss
  void _dismissWithAnimation() {
    if (_isDismissing) return;

    setState(() {
      _isDismissing = true;
    });

    // Reverse animasi untuk efek keluar yang smooth
    _controller.reverse().then((_) {
      widget.onDismiss();
    });
  }

  NotificationConfig get config {
    final scheme = Theme.of(context).colorScheme;
    switch (widget.type) {
      case NotificationType.success:
        return NotificationConfig(
          backgroundColor: scheme.surfaceContainerHighest,
          iconColor: const Color(0xFF588A72),
          textColor: scheme.onSurface,
          icon: Icons.check_circle,
          shadowColor: Colors.black.withValues(alpha: .10),
        );
      case NotificationType.error:
        return NotificationConfig(
          backgroundColor: scheme.surfaceContainerHighest,
          iconColor: const Color(0xFFB96C72),
          textColor: scheme.onSurface,
          icon: Icons.error,
          shadowColor: Colors.black.withValues(alpha: .10),
        );
      case NotificationType.warning:
        return NotificationConfig(
          backgroundColor: scheme.surfaceContainerHighest,
          iconColor: const Color(0xFFB88952),
          textColor: scheme.onSurface,
          icon: Icons.warning,
          shadowColor: Colors.black.withValues(alpha: .10),
        );
      case NotificationType.info:
        return NotificationConfig(
          backgroundColor: scheme.surfaceContainerHighest,
          iconColor: scheme.primary,
          textColor: scheme.onSurface,
          icon: Icons.info,
          shadowColor: Colors.black.withValues(alpha: .10),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final horizontalInset =
        media.size.width >= 600 ? (media.size.width - 560) / 2 : 16.0;
    final belowHeader = media.size.height >= 500 ? 56.h : 8.h;
    return Positioned(
      top: media.padding.top + kToolbarHeight + belowHeader,
      left: horizontalInset,
      right: horizontalInset,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, _slideAnimation.value * 100),
            child: Transform.scale(
              scale: _scaleAnimation.value,
              child: Opacity(
                opacity: _fadeAnimation.value,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: config.backgroundColor,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: config.iconColor.withValues(alpha: .18),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: config.shadowColor,
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        // Icon dengan efek pulse
                        TweenAnimationBuilder<double>(
                          duration: const Duration(milliseconds: 1000),
                          tween: Tween(begin: 0.8, end: 1.0),
                          builder: (context, value, child) {
                            return Transform.scale(
                              scale: value,
                              child: Container(
                                padding: EdgeInsets.all(8.w),
                                decoration: BoxDecoration(
                                  color: config.iconColor.withValues(
                                    alpha: .12,
                                  ),
                                  borderRadius: BorderRadius.circular(8.r),
                                ),
                                child: Icon(
                                  config.icon,
                                  color: config.iconColor,
                                  size: 24.sp,
                                ),
                              ),
                            );
                          },
                        ),
                        SizedBox(width: 12.w),
                        // Content
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.title != null) ...[
                                Text(
                                  widget.title!,
                                  style: TextStyle(
                                    color: config.textColor,
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 4.h),
                              ],
                              Text(
                                widget.message,
                                style: TextStyle(
                                  color: config.textColor,
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Close button dengan hover effect
                        if (widget.actionLabel != null &&
                            widget.onAction != null)
                          TextButton(
                            onPressed: () {
                              widget.onAction!.call();
                              _dismissWithAnimation();
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: config.iconColor,
                              padding: EdgeInsets.symmetric(horizontal: 8.w),
                              minimumSize: Size(0, 36.h),
                            ),
                            child: Text(
                              widget.actionLabel!,
                              maxLines: 1,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 11.sp,
                              ),
                            ),
                          ),
                        GestureDetector(
                          onTap: _dismissWithAnimation,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: EdgeInsets.all(4.w),
                            decoration: BoxDecoration(
                              color: config.iconColor.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(4.r),
                            ),
                            child: Icon(
                              Icons.close,
                              color: config.textColor,
                              size: 16.sp,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// Floating Success Notification (seperti floating action button)
class FloatingSuccessNotification {
  static void show({
    required BuildContext context,
    required String message,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder:
          (context) => FloatingSuccessWidget(
            message: message,
            onDismiss: () async {
              if (overlayEntry.mounted) {
                await Future.delayed(const Duration(milliseconds: 300));
                if (overlayEntry.mounted) {
                  overlayEntry.remove();
                }
              }
            },
          ),
    );

    overlay.insert(overlayEntry);

    Future.delayed(duration, () async {
      if (overlayEntry.mounted) {
        await Future.delayed(const Duration(milliseconds: 300));
        if (overlayEntry.mounted) {
          overlayEntry.remove();
        }
      }
    });
  }
}

class FloatingSuccessWidget extends StatefulWidget {
  final String message;
  final VoidCallback onDismiss;

  const FloatingSuccessWidget({
    super.key,
    required this.message,
    required this.onDismiss,
  });

  @override
  State<FloatingSuccessWidget> createState() => _FloatingSuccessWidgetState();
}

class _FloatingSuccessWidgetState extends State<FloatingSuccessWidget>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _controller.forward();
    _pulseController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _dismissWithAnimation() {
    if (_isDismissing) return;

    setState(() {
      _isDismissing = true;
    });

    _pulseController.stop();
    _controller.reverse().then((_) {
      widget.onDismiss();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 100.h,
      right: 20.w,
      child: AnimatedBuilder(
        animation: Listenable.merge([_controller, _pulseController]),
        builder: (context, child) {
          return Transform.scale(
            scale:
                _scaleAnimation.value *
                (_isDismissing ? 1.0 : _pulseAnimation.value),
            child: GestureDetector(
              onTap: _dismissWithAnimation,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF10B981), Color(0xFF059669)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(25.r),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF10B981).withValues(alpha: 0.4),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, color: Colors.white, size: 20.sp),
                    SizedBox(width: 8.w),
                    Text(
                      widget.message,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// Bottom Sheet Notification (slide up from bottom)
class BottomSheetNotification {
  static void show({
    required BuildContext context,
    required String title,
    required String message,
    required NotificationType type,
    Duration duration = const Duration(seconds: 4),
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder:
          (context) => BottomSheetNotificationWidget(
            title: title,
            message: message,
            type: type,
            onDismiss: () async {
              if (overlayEntry.mounted) {
                await Future.delayed(const Duration(milliseconds: 400));
                if (overlayEntry.mounted) {
                  overlayEntry.remove();
                }
              }
            },
          ),
    );

    overlay.insert(overlayEntry);

    Future.delayed(duration, () async {
      if (overlayEntry.mounted) {
        await Future.delayed(const Duration(milliseconds: 400));
        if (overlayEntry.mounted) {
          overlayEntry.remove();
        }
      }
    });
  }
}

class BottomSheetNotificationWidget extends StatefulWidget {
  final String title;
  final String message;
  final NotificationType type;
  final VoidCallback onDismiss;

  const BottomSheetNotificationWidget({
    super.key,
    required this.title,
    required this.message,
    required this.type,
    required this.onDismiss,
  });

  @override
  State<BottomSheetNotificationWidget> createState() =>
      _BottomSheetNotificationWidgetState();
}

class _BottomSheetNotificationWidgetState
    extends State<BottomSheetNotificationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 1.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _dismissWithAnimation() {
    if (_isDismissing) return;

    setState(() {
      _isDismissing = true;
    });

    _controller.reverse().then((_) {
      widget.onDismiss();
    });
  }

  NotificationConfig get config {
    switch (widget.type) {
      case NotificationType.success:
        return NotificationConfig(
          backgroundColor: Colors.white,
          iconColor: const Color(0xFF10B981),
          textColor: Colors.black87,
          icon: Icons.check_circle,
          shadowColor: Colors.black.withValues(alpha: 0.1),
        );
      case NotificationType.error:
        return NotificationConfig(
          backgroundColor: Colors.white,
          iconColor: const Color(0xFFEF4444),
          textColor: Colors.black87,
          icon: Icons.error,
          shadowColor: Colors.black.withValues(alpha: 0.1),
        );
      case NotificationType.warning:
        return NotificationConfig(
          backgroundColor: Colors.white,
          iconColor: const Color(0xFFF59E0B),
          textColor: Colors.black87,
          icon: Icons.warning,
          shadowColor: Colors.black.withValues(alpha: 0.1),
        );
      case NotificationType.info:
        return NotificationConfig(
          backgroundColor: Colors.white,
          iconColor: const Color(0xFF3B82F6),
          textColor: Colors.black87,
          icon: Icons.info,
          shadowColor: Colors.black.withValues(alpha: 0.1),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SlideTransition(
        position: _slideAnimation,
        child: Material(
          color: Colors.transparent,
          child: Container(
            margin: EdgeInsets.all(16.w),
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              color: config.backgroundColor,
              borderRadius: BorderRadius.circular(16.r),
              boxShadow: [
                BoxShadow(
                  color: config.shadowColor,
                  blurRadius: 20,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.w),
                      decoration: BoxDecoration(
                        color: config.iconColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Icon(
                        config.icon,
                        color: config.iconColor,
                        size: 24.sp,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold,
                              color: config.textColor,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            widget.message,
                            style: TextStyle(
                              fontSize: 14.sp,
                              color: config.textColor.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: _dismissWithAnimation,
                      child: Container(
                        padding: EdgeInsets.all(4.w),
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                        child: Icon(
                          Icons.close,
                          color: Colors.grey[600],
                          size: 16.sp,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Configuration class untuk styling
class NotificationConfig {
  final Color backgroundColor;
  final Color iconColor;
  final Color textColor;
  final IconData icon;
  final Color shadowColor;

  NotificationConfig({
    required this.backgroundColor,
    required this.iconColor,
    required this.textColor,
    required this.icon,
    required this.shadowColor,
  });
}

// Helper class untuk kemudahan penggunaan
class NotificationHelper {
  static void showSuccess({
    required BuildContext context,
    required String message,
    String? title,
    Duration duration = const Duration(seconds: 3),
  }) {
    CustomNotification.show(
      context: context,
      message: message,
      type: NotificationType.success,
      title: title,
      duration: duration,
    );
  }

  static void showError({
    required BuildContext context,
    required String message,
    String? title,
    Duration duration = const Duration(seconds: 3),
  }) {
    CustomNotification.show(
      context: context,
      message: message,
      type: NotificationType.error,
      title: title,
      duration: duration,
    );
  }

  static void showWarning({
    required BuildContext context,
    required String message,
    String? title,
    Duration duration = const Duration(seconds: 3),
  }) {
    CustomNotification.show(
      context: context,
      message: message,
      type: NotificationType.warning,
      title: title,
      duration: duration,
    );
  }

  static void showInfo({
    required BuildContext context,
    required String message,
    String? title,
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    CustomNotification.show(
      context: context,
      message: message,
      type: NotificationType.info,
      title: title,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void showFloatingSuccess({
    required BuildContext context,
    required String message,
    Duration duration = const Duration(seconds: 3),
  }) {
    FloatingSuccessNotification.show(
      context: context,
      message: message,
      duration: duration,
    );
  }

  static void showBottomSheet({
    required BuildContext context,
    required String title,
    required String message,
    required NotificationType type,
    Duration duration = const Duration(seconds: 4),
  }) {
    BottomSheetNotification.show(
      context: context,
      title: title,
      message: message,
      type: type,
      duration: duration,
    );
  }
}
