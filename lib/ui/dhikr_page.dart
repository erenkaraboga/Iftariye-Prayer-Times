import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import 'tesbih.dart';
import 'theme.dart';

class DhikrPage extends StatelessWidget {
  const DhikrPage({super.key, required this.state});

  final AppState state;

  void _count() => state.countDhikr()
      ? HapticFeedback.heavyImpact()
      : HapticFeedback.lightImpact();

  Future<void> _save(BuildContext context) async {
    final name = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _SaveSheet(count: state.dhikr),
    );
    if (name == null) return;
    state.saveDhikr(name);
    HapticFeedback.mediumImpact();
  }

  void _showLog(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => ListenableBuilder(
      listenable: state,
      builder: (context, _) => _LogSheet(state: state),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    final n = state.dhikr, target = state.dhikrTarget;
    final inRound = n == 0 ? 0 : (n - 1) % target + 1;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Zikirmatik'),
        actions: [
          IconButton(
            tooltip: 'Sıfırla',
            onPressed: n == 0
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    state.resetDhikr();
                  },
            icon: const Icon(Icons.restart_alt),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 33, label: Text('33')),
                ButtonSegment(value: 99, label: Text('99')),
                ButtonSegment(value: 100, label: Text('100')),
              ],
              selected: {target},
              onSelectionChanged: (v) => state.setDhikrTarget(v.first),
            ),
            Expanded(
              child: Semantics(
                button: true,
                label: 'Say. $n',
                excludeSemantics: true,
                onTap: _count,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (_) => _count(),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: AspectRatio(
                          aspectRatio: 1 / 1.16,
                          child: LayoutBuilder(
                            builder: (context, box) => Stack(
                              children: [
                                Positioned.fill(
                                  child: Tesbih(count: inRound, target: target),
                                ),
                                Positioned(
                                  top: box.maxWidth * 0.36,
                                  left: box.maxWidth * 0.32,
                                  width: box.maxWidth * 0.36,
                                  height: box.maxWidth * 0.28,
                                  child: FittedBox(
                                    child: Column(
                                      children: [
                                        Text(
                                          '$inRound',
                                          style: t.textTheme.displayLarge
                                              ?.copyWith(
                                                fontSize: 84,
                                                height: 1,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                        Text(
                                          n > target
                                              ? 'Toplam $n'
                                              : '$target tane',
                                          style: TextStyle(
                                            fontSize: 21,
                                            color: c.onSurfaceVariant,
                                            fontFeatures: tabular,
                                          ),
                                        ),
                                      ],
                                    ),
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
              ),
            ),
            Text(
              'Saymak için tesbihe dokunun',
              style: TextStyle(color: c.onSurfaceVariant, fontSize: 15),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: () => _showLog(context),
                      icon: const Icon(Icons.history),
                      label: Text('Kayıtlar (${state.dhikrLog.length})'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: n == 0 ? null : () => _save(context),
                      icon: const Icon(Icons.check),
                      label: const Text('Bitir, kaydet'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SaveSheet extends StatefulWidget {
  const _SaveSheet({required this.count});

  final int count;

  @override
  State<_SaveSheet> createState() => _SaveSheetState();
}

class _SaveSheetState extends State<_SaveSheet> {
  static const _names = [
    'Sübhânallah',
    'Elhamdülillâh',
    'Allâhu ekber',
    'Lâ ilâhe illallâh',
    'Estağfirullah',
    'Salavat',
  ];
  final _custom = TextEditingController();

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _custom.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      24,
      0,
      24,
      28 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${widget.count} kez ne çektiniz?',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final name in _names)
              ActionChip(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                label: Text(name, style: const TextStyle(fontSize: 17)),
                onPressed: () => Navigator.pop(context, name),
              ),
          ],
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _custom,
          textCapitalization: TextCapitalization.sentences,
          maxLength: 40,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: 'Başka bir zikir yazın',
            counterText: '',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: 'Kaydet',
              onPressed: _submit,
              icon: const Icon(Icons.check),
            ),
          ),
        ),
      ],
    ),
  );
}

class _LogSheet extends StatelessWidget {
  const _LogSheet({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    final log = state.dhikrLog;
    final today = log
        .where((r) => dateKey(r.at) == dateKey(state.now))
        .fold(0, (sum, r) => sum + r.count);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.75,
      ),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(24, 0, 12, 32),
        children: [
          Text('Zikir kayıtları', style: t.textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(
            log.isEmpty
                ? 'Henüz kayıt yok. Zikriniz bitince "Bitir, kaydet"e dokunun.'
                : 'Bugün toplam $today',
            style: TextStyle(color: c.onSurfaceVariant, fontSize: 16),
          ),
          const SizedBox(height: 10),
          for (final r in log)
            Row(
              children: [
                SizedBox(
                  width: 74,
                  child: Text(
                    '${r.count}',
                    style: t.textTheme.headlineMedium?.copyWith(
                      color: c.primary,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        DateFormat('d MMMM, HH:mm', 'tr').format(r.at),
                        style: TextStyle(color: c.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Kaydı sil',
                  onPressed: () => state.deleteDhikr(r),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
