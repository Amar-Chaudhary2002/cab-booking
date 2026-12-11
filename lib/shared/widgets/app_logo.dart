import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Ryvo brand mark: a rounded tile with a route that runs from an origin dot
/// to a destination dot. Drawn in code, so no image assets are needed.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 72,
    this.showWordmark = false,
    this.onBrand = false,
  });

  final double size;
  final bool showWordmark;

  /// Inverted (white tile, violet route) for use on brand-coloured
  /// backgrounds, where the regular violet tile would disappear.
  final bool onBrand;

  @override
  Widget build(BuildContext context) {
    final mark = Semantics(
      label: 'Ryvo',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.28),
            color: onBrand ? Colors.white : null,
            gradient: onBrand
                ? null
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.violet, AppColors.violetDeep],
                  ),
          ),
          child: CustomPaint(painter: _RouteMarkPainter(onBrand: onBrand)),
        ),
      ),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.22),
        Text(
          'ryvo',
          style: TextStyle(
            fontSize: size * 0.6,
            fontWeight: FontWeight.w800,
            letterSpacing: -size * 0.02,
            color: onBrand
                ? Colors.white
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _RouteMarkPainter extends CustomPainter {
  const _RouteMarkPainter({required this.onBrand});

  final bool onBrand;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final start = Offset(s * 0.3, s * 0.7);
    final end = Offset(s * 0.7, s * 0.3);

    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(s * 0.3, s * 0.42, s * 0.7, s * 0.58, end.dx, end.dy);

    canvas
      ..drawPath(
        path,
        Paint()
          ..color = onBrand ? AppColors.violet : Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.085
          ..strokeCap = StrokeCap.round,
      )
      ..drawCircle(start, s * 0.095, Paint()..color = AppColors.mintLight)
      ..drawCircle(
        end,
        s * 0.095,
        Paint()..color = onBrand ? AppColors.violet : Colors.white,
      )
      ..drawCircle(
        end,
        s * 0.04,
        Paint()..color = onBrand ? Colors.white : AppColors.violet,
      );
  }

  @override
  bool shouldRepaint(_RouteMarkPainter oldDelegate) =>
      oldDelegate.onBrand != onBrand;
}
