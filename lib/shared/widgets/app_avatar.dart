import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_dimensions.dart';
import '../../core/extensions/context_extensions.dart';

/// Cached network image that always supplies its own themed placeholder and
/// error widgets (the package defaults are not theme-aware).
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    required this.url,
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallback,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;

  /// Shown while loading and on error.
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final placeholder =
        fallback ?? ColoredBox(color: context.colors.surfaceContainerHigh);
    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: fit,
      placeholder: (_, _) => placeholder,
      errorWidget: (_, _, _) => placeholder,
    );
  }
}

/// Circular avatar: photo when available, otherwise initials.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    required this.name,
    super.key,
    this.imageUrl,
    this.size = AppSizes.avatarMd,
  });

  final String name;
  final String? imageUrl;
  final double size;

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty);
    final letters = parts.take(2).map((part) => part[0].toUpperCase()).join();
    return letters.isEmpty ? '?' : letters;
  }

  @override
  Widget build(BuildContext context) {
    final initials = Container(
      alignment: Alignment.center,
      color: context.colors.primaryContainer,
      child: Text(
        _initials,
        style: TextStyle(
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          color: context.colors.onPrimaryContainer,
        ),
      ),
    );

    return Semantics(
      label: '$name profile picture',
      image: true,
      child: ClipOval(
        child: SizedBox.square(
          dimension: size,
          child: imageUrl == null || imageUrl!.isEmpty
              ? initials
              : AppNetworkImage(url: imageUrl!, fallback: initials),
        ),
      ),
    );
  }
}
