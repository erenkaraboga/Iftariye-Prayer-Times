import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'crescent.dart';
import 'theme.dart';

/// İlk kurulumda, konum seçildikten sonra bir kez gösterilen dua ricası.
Future<void> showDuaRequest(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: const Color(0xFF1A2354),
  builder: (context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      28,
      28,
      28,
      24 + MediaQuery.viewPaddingOf(context).bottom,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: reduceMotion(context)
                ? Duration.zero
                : const Duration(milliseconds: 1600),
            builder: (context, lit, _) => CustomPaint(
              size: const Size.square(104),
              painter: CrescentPainter(AlwaysStoppedAnimation(lit)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Sizden bir dua rica ediyoruz',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: Mahya.display,
            fontSize: 28,
            height: 1.2,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Bizim için, sevdiklerimiz için ve vefat etmiş yakınlarımız için '
          'gönlünüzden bir dua eder misiniz? Dilerseniz bir Fâtiha da '
          'okuyabilirsiniz.\n\n'
          'Allah sizden razı olsun, dualarınızı kabul etsin.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 19, height: 1.5, color: Color(0xFFE3E8FF)),
        ),
        const SizedBox(height: 26),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          onPressed: () {
            HapticFeedback.mediumImpact();
            Navigator.pop(context);
          },
          child: const Text(
            'Âmin',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  ),
);
