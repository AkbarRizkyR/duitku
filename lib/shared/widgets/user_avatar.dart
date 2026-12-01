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
  final String? avatarBase64;
  final int? colorValue;
  final double size;
  final Color? borderColor;

  Uint8List? _decodeBytes() {
    if (avatarBase64 == null || avatarBase64!.isEmpty) return null;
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
      child: bytes != null
          ? Image.memory(
              bytes,
              width: size,
              height: size,
              fit: BoxFit.cover,
              gaplessPlayback: true,
            )
          : Text(
              initial,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: size * 0.4,
                color: fgColor,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }
}
