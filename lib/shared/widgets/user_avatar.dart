import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.avatarBase64,
    this.colorValue,
    this.size = 42,
    this.borderColor,
  });

  final String name;

  /// Mendukung URL publik Supabase Storage (`https://...`) maupun string base64.
  final String? avatarBase64;
  final int? colorValue;
  final double size;
  final Color? borderColor;

  bool get _isNetworkUrl =>
      avatarBase64 != null &&
      (avatarBase64!.startsWith('http://') ||
          avatarBase64!.startsWith('https://'));

  Uint8List? _decodeBytes() {
    if (avatarBase64 == null || avatarBase64!.isEmpty || _isNetworkUrl) {
      return null;
    }
    try {
      return base64Decode(avatarBase64!);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bytes = _decodeBytes();
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'D';
    final bgColor = colorValue != null
        ? Color(colorValue!)
        : theme.colorScheme.primaryContainer;
    final fgColor = colorValue != null
        ? Colors.white
        : theme.colorScheme.primary;

    Widget content;
    if (_isNetworkUrl) {
      content = Image.network(
        avatarBase64!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Text(
          initial,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: size * 0.4,
            color: fgColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    } else if (bytes != null) {
      content = Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    } else {
      content = Text(
        initial,
        style: theme.textTheme.titleMedium?.copyWith(
          fontSize: size * 0.4,
          color: fgColor,
          fontWeight: FontWeight.w700,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.5)
            : null,
      ),
      alignment: Alignment.center,
      child: content,
    );
  }
}
