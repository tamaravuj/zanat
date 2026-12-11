import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';

/// Krug sa profilnom slikom, a ako je nema, sa inicijalima.
class UserAvatar extends StatelessWidget {
  final String name;
  final Uint8List? bytes;
  final double radius;
  final double fontSize;

  const UserAvatar({
    super.key,
    required this.name,
    this.bytes,
    this.radius = 23,
    this.fontSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = bytes != null && bytes!.isNotEmpty;
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary,
      backgroundImage: hasPhoto ? MemoryImage(bytes!) : null,
      child: hasPhoto
          ? null
          : Text(
              initials(name),
              style: TextStyle(
                color: Colors.white,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }
}
