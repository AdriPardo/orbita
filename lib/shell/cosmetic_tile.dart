import 'package:material_ui/material_ui.dart';

import 'package:orbita/game/presentation.dart';
import 'package:orbita/progression/cosmetics.dart';
import 'package:orbita/shell/strings.dart';
import 'package:orbita/shell/orbita_colors.dart';
import 'package:orbita/shell/orbita_widgets.dart';

/// Small preview of a cosmetic: theme colors with an orbit, a planet look,
/// a rocket, or a trail.
class CosmeticPreview extends StatelessWidget {
  const CosmeticPreview({required this.cosmetic, super.key});

  final Cosmetic cosmetic;

  @override
  Widget build(BuildContext context) {
    switch (cosmetic.slot) {
      case CosmeticSlot.theme:
        final ThemeColors? colors = themeColors[cosmetic.id];
        if (colors == null) {
          return const SizedBox(width: 48, height: 48);
        }
        return Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: OrbitaColors.cream, width: 2),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[colors.background, colors.backgroundBottom],
            ),
          ),
          child: CustomPaint(painter: _OrbitPainter(colors.rail)),
        );
      case CosmeticSlot.objectSkin:
        return SizedBox(
          width: 48,
          height: 48,
          child: CustomPaint(painter: _ShapePainter(cosmetic.id)),
        );
      case CosmeticSlot.container:
        return Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: OrbitaColors.surfaceHigh,
            borderRadius: BorderRadius.circular(12),
            border: cosmetic.id == CosmeticIds.containerSlim
                ? Border.all(color: OrbitaColors.sorting[0], width: 2)
                : null,
          ),
          child: Icon(
            cosmetic.id == CosmeticIds.containerSlim
                ? Icons.flight_rounded
                : Icons.rocket_launch_rounded,
            color: OrbitaColors.cream,
          ),
        );
      case CosmeticSlot.title:
        return Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: OrbitaColors.surfaceHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: OrbitaColors.sun, width: 2),
          ),
          child: Icon(
            cosmetic.coinPrice != null
                ? Icons.workspace_premium_rounded
                : cosmetic.achievementId != null
                ? Icons.emoji_events_rounded
                : Icons.military_tech_rounded,
            color: OrbitaColors.sun,
          ),
        );
      case CosmeticSlot.background:
        return Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: OrbitaColors.surfaceHigh,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(switch (cosmetic.id) {
            CosmeticIds.backgroundDots => Icons.more_vert_rounded,
            CosmeticIds.backgroundStripe => Icons.view_week_rounded,
            _ => Icons.crop_portrait_rounded,
          }, color: OrbitaColors.mist),
        );
    }
  }
}

/// A tilted orbit with one planet on it, in the theme's orbit color.
class _OrbitPainter extends CustomPainter {
  _OrbitPainter(this.orbit);

  final Color orbit;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.4);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: size.width * 0.72,
        height: size.height * 0.36,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = orbit,
    );
    canvas.restore();
    canvas.drawCircle(c, size.width * 0.11, Paint()..color = OrbitaColors.sun);
    canvas.drawCircle(
      c + Offset(size.width * 0.3, -size.height * 0.13),
      size.width * 0.06,
      Paint()..color = OrbitaColors.sorting[0],
    );
  }

  @override
  bool shouldRepaint(_OrbitPainter oldDelegate) => oldDelegate.orbit != orbit;
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.id);

  final String id;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = OrbitaColors.sorting[0];
    final Rect rect = Offset.zero & size;
    final Rect inner = rect.deflate(6);
    switch (id) {
      case CosmeticIds.skinRound:
        canvas.drawCircle(rect.center, inner.width / 2, paint);
      case CosmeticIds.skinDiamond:
        canvas.drawPath(
          Path()
            ..moveTo(inner.center.dx, inner.top)
            ..lineTo(inner.right, inner.center.dy)
            ..lineTo(inner.center.dx, inner.bottom)
            ..lineTo(inner.left, inner.center.dy)
            ..close(),
          paint,
        );
      case CosmeticIds.skinHexagon:
        final Path p = Path();
        for (var i = 0; i < 6; i++) {
          final double a = 3.14159 / 6 + i * 3.14159 / 3;
          final Offset o =
              inner.center + Offset.fromDirection(a, inner.width / 2);
          i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
        }
        canvas.drawPath(p..close(), paint);
      case CosmeticIds.skinStar:
        final Path p = Path();
        for (var i = 0; i < 10; i++) {
          final double a = -3.14159 / 2 + i * 3.14159 / 5;
          final double r = i.isEven ? inner.width / 2 : inner.width / 4.4;
          final Offset o = inner.center + Offset.fromDirection(a, r);
          i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
        }
        canvas.drawPath(p..close(), paint);
      default:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: rect.center,
              width: inner.width,
              height: inner.height * 0.8,
            ),
            const Radius.circular(10),
          ),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(_ShapePainter oldDelegate) => oldDelegate.id != id;
}

/// One cosmetic row with its preview, name, detail, and action.
class CosmeticTile extends StatelessWidget {
  const CosmeticTile({
    required this.cosmetic,
    required this.action,
    this.highlight = false,
    this.onTap,
    this.detail,
    super.key,
  });

  /// Replaces the cosmetic's own detail line, e.g. with how to unlock it.
  final String? detail;

  final Cosmetic cosmetic;
  final Widget action;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Strings s = Strings.of(context);
    return OrbitaCard(
      padding: const EdgeInsets.all(12),
      border: highlight ? OrbitaColors.sun : null,
      onTap: onTap,
      child: Row(
        children: <Widget>[
          CosmeticPreview(cosmetic: cosmetic),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  s.cosmeticName(cosmetic),
                  style: const TextStyle(
                    color: OrbitaColors.cream,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  detail ?? s.cosmeticDetail(cosmetic),
                  style: const TextStyle(
                    color: OrbitaColors.mist,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          action,
        ],
      ),
    );
  }
}

String slotTitle(Strings s, CosmeticSlot slot) {
  return switch (slot) {
    CosmeticSlot.theme => s.themes,
    CosmeticSlot.objectSkin => s.skins,
    CosmeticSlot.container => s.containers,
    CosmeticSlot.background => s.backgrounds,
    CosmeticSlot.title => s.titles,
  };
}
