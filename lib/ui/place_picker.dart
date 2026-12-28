import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/places.dart';
import '../models.dart';
import '../services/location.dart';
import 'dua_request.dart';

Future<void> showPlacePicker(BuildContext context, AppState state) =>
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlacePicker(state: state, onDone: Navigator.pop),
      ),
    );

class PlacePicker extends StatefulWidget {
  const PlacePicker({super.key, required this.state, this.onDone});

  final AppState state;

  /// İlk açılışta null; konum seçilince ana ekran kendiliğinden gelir.
  final void Function(BuildContext)? onDone;

  @override
  State<PlacePicker> createState() => _PlacePickerState();
}

/// Önce il, sonra o ilin ilçeleri.
class _PlacePickerState extends State<PlacePicker> {
  final _search = TextEditingController();
  String? _province;
  bool _busy = false;
  String? _error;

  PlaceIndex get _places => widget.state.places;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _show(String? province) {
    FocusScope.of(context).unfocus();
    _search.clear();
    setState(() {
      _province = province;
      _error = null;
    });
  }

  Future<void> _choose(Future<Place> Function() find) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final first = widget.state.place == null;
    // İlk açılışta bu ekran, konum seçilince yerini ana ekrana bırakır.
    final navigator = Navigator.of(context);
    try {
      await widget.state.setPlace(await find());
      if (first) {
        await widget.state.notifications?.requestPermission();
        await widget.state.refreshPermissions();
      }
      if (mounted) widget.onDone?.call(context);
    } on UserError catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Vakitler alınamadı. İnternet bağlantınızı kontrol edin.';
    }
    if (mounted) setState(() => _busy = false);
    if (first && widget.state.place != null && navigator.mounted) {
      await showDuaRequest(navigator.context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final province = _province;
    return PopScope(
      canPop: province == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _show(null);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: province == null
              ? null
              : BackButton(onPressed: _busy ? null : () => _show(null)),
          title: Text(
            province == null ? 'İlinizi seçin' : '$province, ilçe seçin',
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (province == null) ...[
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(54),
                          ),
                          onPressed: _busy
                              ? null
                              : () => _choose(() => locate(_places)),
                          icon: const Icon(Icons.my_location),
                          label: const Text('Konumumu bul'),
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: province == null ? 'İl ara' : 'İlçe ara',
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: c.surfaceContainer,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      if (_busy)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: LinearProgressIndicator(
                            semanticsLabel: 'Vakitler alınıyor',
                          ),
                        ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            _error!,
                            style: TextStyle(color: c.error),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: province == null
                      ? _provinceList()
                      : _districtList(province),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _provinceList() {
    final results = _places.provinces(_search.text);
    if (results.isEmpty) return _message('Bu adla bir il yok.');
    return ListView.builder(
      key: const ValueKey('il'),
      itemCount: results.length,
      itemBuilder: (context, i) {
        final r = results[i];
        return _row(
          title: r.name,
          // İl yerine ilçe adı yazan kişi de doğru ili bulsun.
          note: r.district == null ? null : '${r.district} bu ilde',
          selected: r.name == widget.state.place?.province,
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _show(r.name),
        );
      },
    );
  }

  Widget _districtList(String province) {
    final results = _places.districts(province, _search.text);
    if (results.isEmpty) {
      return _message(
        'Diyanet bu ilçe için ayrı vakit yayımlamıyor. '
        'Listenin başındaki il merkezini seçin.',
      );
    }
    return ListView.builder(
      key: ValueKey(province),
      itemCount: results.length,
      itemBuilder: (context, i) {
        final p = results[i];
        final selected = p.id == widget.state.place?.id;
        return _row(
          title: p.district,
          note: p.isCentre ? 'İl merkezi ve listede olmayan ilçeler' : null,
          selected: selected,
          trailing: selected ? const Icon(Icons.check) : null,
          onTap: () => _choose(() async => p),
        );
      },
    );
  }

  Widget _message(String text) => Padding(
    padding: const EdgeInsets.all(28),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 16),
    ),
  );

  Widget _row({
    required String title,
    required String? note,
    required bool selected,
    required Widget? trailing,
    required VoidCallback onTap,
  }) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 24),
    enabled: !_busy,
    selected: selected,
    title: Text(title, style: const TextStyle(fontSize: 18)),
    subtitle: note == null ? null : Text(note),
    trailing: trailing,
    onTap: onTap,
  );
}
