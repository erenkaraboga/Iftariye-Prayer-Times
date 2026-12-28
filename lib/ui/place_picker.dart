import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/location.dart';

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

class _PlacePickerState extends State<PlacePicker> {
  String _query = '';
  bool _busy = false;
  String? _error;

  Future<void> _choose(Future<Place> Function() find) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final first = widget.state.place == null;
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
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final results = widget.state.places.search(_query);
    return Scaffold(
      appBar: AppBar(title: const Text('Neredesiniz?')),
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
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                      onPressed: _busy
                          ? null
                          : () => _choose(() => locate(widget.state.places)),
                      icon: _busy
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                      label: Text(_busy ? 'Vakitler alınıyor' : 'Konumumu bul'),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: 'İl veya ilçe ara',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: t.colorScheme.surfaceContainer,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _error!,
                          style: TextStyle(color: t.colorScheme.error),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: results.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(28),
                        child: Text(
                          'Bu adla bir ilçe yok. Diyanet bazı merkez ilçeleri il adıyla yayımlıyor; ilinizi arayın.',
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.builder(
                        itemCount: results.length,
                        itemBuilder: (context, i) {
                          final p = results[i];
                          final selected = p.id == widget.state.place?.id;
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 24,
                            ),
                            enabled: !_busy,
                            selected: selected,
                            title: Text(p.district),
                            subtitle: Text(
                              p.isCentre ? 'İl merkezi' : p.province,
                            ),
                            trailing: selected ? const Icon(Icons.check) : null,
                            onTap: () => _choose(() async => p),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
