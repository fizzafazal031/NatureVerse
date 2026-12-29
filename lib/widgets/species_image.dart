import 'package:flutter/material.dart';

/// Displays either a bundled asset image or a network image URL while preserving
/// exact sizing, BoxFit, and error fallback behavior.
Widget buildSpeciesImage(
  String? source, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
}) {
  final path = (source ?? '').trim();
  final fallback = errorBuilder ??
      (context, error, stackTrace) => SizedBox(
            width: width,
            height: height,
            child: const Icon(Icons.image_not_supported),
          );

  if (path.startsWith('http://') || path.startsWith('https://')) {
    return Image.network(
      path,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: fallback,
    );
  }

  if (path.isEmpty) {
    return SizedBox(
      width: width,
      height: height,
      child: const Icon(Icons.image_not_supported),
    );
  }

  return Image.asset(
    path,
    width: width,
    height: height,
    fit: fit,
    errorBuilder: fallback,
  );
}
