import 'package:flutter/material.dart';
import 'package:flutter_linkify/flutter_linkify.dart';
import 'package:url_launcher/url_launcher.dart';

import 'notification.dart';

/// Renders task text with tappable URLs while leaving non-link taps untouched.
class LinkableTaskText extends StatelessWidget {
  const LinkableTaskText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow = TextOverflow.clip,
    this.textAlign,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow overflow;
  final TextAlign? textAlign;

  Future<void> _openLink(BuildContext context, String value) async {
    final trimmed = value.trim();
    final candidate = Uri.tryParse(trimmed);
    final uri = candidate != null && candidate.hasScheme
        ? candidate
        : Uri.tryParse('https://$trimmed');

    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      NotificationHelper.showError(
        context: context,
        message: 'Tautan tidak valid dan tidak dapat dibuka.',
      );
      return;
    }

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && context.mounted) {
        NotificationHelper.showError(
          context: context,
          message: 'Tautan tidak dapat dibuka.',
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      NotificationHelper.showError(
        context: context,
        message: 'Tautan tidak dapat dibuka.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final baseStyle =
        style ??
        Theme.of(context).textTheme.bodyMedium ??
        TextStyle(color: scheme.onSurface);
    final linkColor = scheme.brightness == Brightness.dark
        ? Color.lerp(scheme.primary, scheme.onSurface, .24)!
        : scheme.primary;

    return Linkify(
      text: text,
      linkifiers: [UrlLinkifier()],
      options: const LinkifyOptions(looseUrl: true),
      onOpen: (link) => _openLink(context, link.url),
      style: baseStyle.copyWith(color: baseStyle.color ?? scheme.onSurface),
      linkStyle: baseStyle.copyWith(
        color: linkColor,
        decoration: TextDecoration.underline,
        decorationColor: linkColor,
        fontWeight: FontWeight.w600,
      ),
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign ?? TextAlign.start,
    );
  }
}
