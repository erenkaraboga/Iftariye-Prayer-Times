import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

typedef LampItem = ({IconData icon, String label});

/// Yüzen alt menü. Seçili sekmenin lambası çubuktan yükselir ve
/// sekmeden sekmeye kayar; çubuk altında ona yer açar.
class LampNav extends StatelessWidget {
  const LampNav({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
    this.fade,
  });

  /// Çubuğun altından geçen içeriği bu renge doğru soldurur.
  final Color? fade;
  final List<LampItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  static const height = 66.0, rise = 20.0;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final to = fade ?? Colors.transparent;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [to.withValues(alpha: 0), to, to],
            stops: const [0, 0.55, 1],
          ),
        ),
        padding: EdgeInsets.fromLTRB(14, 0, 14, bottom > 0 ? bottom + 2 : 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SizedBox(
              height: height + rise,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: index.toDouble()),
                duration: reduceMotion(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 460),
                curve: Curves.easeOutBack,
                builder: (context, at, _) => CustomPaint(
                  painter: _BarPainter(at, items.length),
                  child: Row(
                    children: [
                      for (final (i, item) in items.indexed)
                        Expanded(
                          child: _Item(
                            item: item,
                            selected: i == index,
                            lift: (1 - (at - i).abs()).clamp(0.0, 1.0),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onSelect(i);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.item,
    required this.selected,
    required this.lift,
    required this.onTap,
  });

  final LampItem item;
  final bool selected;
  final double lift;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: item.label,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: LampNav.rise + 11 - 17 * lift,
            child: Icon(
              item.icon,
              size: 25 + 2 * lift,
              color: Color.lerp(const Color(0xFFC3CBEE), Mahya.night, lift),
            ),
          ),
          Positioned(
            bottom: 9,
            child: Text(
              item.label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: Color.lerp(const Color(0xFFC3CBEE), Mahya.bulb, lift),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.at, this.count);

  final double at;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    const top = LampNav.rise, r = 25.0, notch = 38.0, corner = 26.0;
    final w = size.width, h = size.height;
    final x = (at + 0.5) * w / count;
    final a = (x - notch).clamp(corner * 0.55, w),
        b = (x + notch).clamp(0.0, w - corner * 0.55);
    final bar = Path()
      ..moveTo(0, top + corner)
      ..quadraticBezierTo(0, top, corner * 0.55, top)
      ..lineTo(a, top)
      ..cubicTo(x - 24, top, x - 27, top + 31, x, top + 31)
      ..cubicTo(x + 27, top + 31, x + 24, top, b, top)
      ..lineTo(w - corner * 0.55, top)
      ..quadraticBezierTo(w, top, w, top + corner)
      ..lineTo(w, h - corner)
      ..quadraticBezierTo(w, h, w - corner, h)
      ..lineTo(corner, h)
      ..quadraticBezierTo(0, h, 0, h - corner)
      ..close();
    canvas
      ..drawPath(
        bar,
        Paint()
          ..color = const Color(0x66050820)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      )
      ..drawPath(
        bar,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A3576), Color(0xFF1A2354)],
          ).createShader(Offset.zero & size),
      );
    final lamp = Offset(x, top + 7.5);
    canvas
      ..drawCircle(
        lamp,
        r * 1.5,
        Paint()
          ..color = Mahya.bulb.withValues(alpha: 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 11),
      )
      ..drawCircle(
        lamp,
        r,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.3, -0.5),
            colors: [Mahya.bulbCore, Mahya.bulb],
          ).createShader(Rect.fromCircle(center: lamp, radius: r)),
      );
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.at != at || old.count != count;
}
