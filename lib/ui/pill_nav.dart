import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// [icon] boşsa tesbih simgesi çizilir.
typedef NavItem = ({IconData? icon, String label});

/// Yüzen alt menü. Her sekmenin adı hep görünür. Seçilinin arkasındaki kutu
/// sekmeden sekmeye kayar; rengi ana ekrandaki sıradaki vakit kutusuyla aynıdır.
class PillNav extends StatelessWidget {
  const PillNav({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
    this.fade,
  });

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  /// Çubuğun altından geçen içeriği bu renge doğru soldurur.
  final Color? fade;

  static const _pad = 6.0;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final to = fade ?? Mahya.night.withValues(alpha: 0);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [to.withValues(alpha: 0), to],
            stops: const [0, 0.5],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, bottom > 0 ? bottom + 4 : 12),
          child: Center(
            heightFactor: 1,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 440),
              height: 70,
              padding: const EdgeInsets.all(_pad),
              decoration: BoxDecoration(
                color: const Color(0xFF1C2658),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: const Color(0xFF36427F)),
              ),
              child: Stack(
                children: [
                  AnimatedAlign(
                    duration: reduceMotion(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment(index * 2 / (items.length - 1) - 1, 0),
                    child: FractionallySizedBox(
                      widthFactor: 1 / items.length,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Mahya.bulb,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, item) in items.indexed)
                        Expanded(
                          child: _Item(
                            item: item,
                            selected: i == index,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onSelect(i);
                            },
                          ),
                        ),
                    ],
                  ),
                ],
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
    required this.onTap,
  });

  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Mahya.night : const Color(0xFFDDE3FB);
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.icon case final icon?)
                  Icon(icon, size: 26, color: color)
                else
                  CustomPaint(
                    size: const Size.square(26),
                    painter: _BeadsIcon(color),
                  ),
                const SizedBox(height: 3),
                Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.15,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BeadsIcon extends CustomPainter {
  _BeadsIcon(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 26, p = Paint()..color = color;
    final c = Offset(13 * u, 10.5 * u);
    for (var i = 0; i < 9; i++) {
      final a = pi / 2 + (i + 1) * 2 * pi / 10;
      canvas.drawCircle(c + Offset(cos(a), sin(a)) * 7.8 * u, 2.15 * u, p);
    }
    canvas.drawPath(
      Path()
        ..moveTo(13 * u, 15.6 * u)
        ..lineTo(15 * u, 19 * u)
        ..lineTo(16 * u, 24.8 * u)
        ..lineTo(10 * u, 24.8 * u)
        ..lineTo(11 * u, 19 * u)
        ..close(),
      p,
    );
  }

  @override
  bool shouldRepaint(_BeadsIcon old) => old.color != color;
}
