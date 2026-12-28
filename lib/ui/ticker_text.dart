import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Sağdan sola ağır ağır akan tek satır yazı.
class TickerText extends StatefulWidget {
  const TickerText({super.key, required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<TickerText> createState() => _TickerTextState();
}

class _TickerTextState extends State<TickerText>
    with SingleTickerProviderStateMixin {
  static const _speed = 38.0; // piksel/saniye; yaşlı gözler için yavaş
  static const _gap = 72.0;
  late final _c = AnimationController(vsync: this);
  double _width = 0;

  void _measure() {
    final painter = TextPainter(
      text: TextSpan(
        text: widget.text,
        style: DefaultTextStyle.of(context).style.merge(widget.style),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width + 2;
    painter.dispose();
    if (width == _width) return;
    _width = width;
    _c.duration = Duration(
      milliseconds: ((width + _gap) / _speed * 1000).round(),
    );
    reduceMotion(context) ? _c.stop() : _c.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _measure();
  }

  @override
  void didUpdateWidget(TickerText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _c.value = 0;
      _measure();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) {
      return Text(
        widget.text,
        style: widget.style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
    final line = Text(
      widget.text,
      style: widget.style,
      maxLines: 1,
      softWrap: false,
    );
    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final copies = (box.maxWidth / (_width + _gap)).ceil() + 1;
          return ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => const LinearGradient(
              colors: [
                Colors.transparent,
                Colors.white,
                Colors.white,
                Colors.transparent,
              ],
              stops: [0, 0.07, 0.93, 1],
            ).createShader(r),
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.centerLeft,
                maxWidth: double.infinity,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(24 - _c.value * (_width + _gap), 0),
                    child: child,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < copies; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: _gap),
                          child: SizedBox(width: _width, child: line),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
