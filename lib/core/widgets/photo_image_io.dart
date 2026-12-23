import 'dart:io';

import 'package:flutter/widgets.dart';

/// The stored photo as an image, or null when there is nothing to show.
Widget? photoImage(String? path, {required double size, Widget Function()? placeholder, Widget Function()? onError}) {
  if (path == null || path.isEmpty || !File(path).existsSync()) return null;
  return Image.file(
    File(path),
    width: size,
    height: size,
    fit: BoxFit.cover,
    frameBuilder: (_, child, frame, wasSync) =>
        frame == null && !wasSync ? (placeholder?.call() ?? const SizedBox.shrink()) : child,
    errorBuilder: (_, __, ___) => onError?.call() ?? const SizedBox.shrink(),
  );
}
