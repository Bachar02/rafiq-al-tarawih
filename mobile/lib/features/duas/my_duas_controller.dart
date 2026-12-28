import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/my_duas.dart';

final myDuasStoreProvider = Provider<MyDuasStore>((ref) => MyDuasStore(ref.read(preferencesProvider)));

/// The user's own duas, in their order (PLAN.md §53.4).
final myDuasProvider = NotifierProvider<MyDuasController, List<MyDua>>(MyDuasController.new);

/// A change shows at once and is then saved; each returns whether it was
/// saved, so the screen can say when the phone refused.
class MyDuasController extends Notifier<List<MyDua>> {
  @override
  List<MyDua> build() => ref.read(myDuasStoreProvider).load();

  MyDua? byId(String id) => state.where((d) => d.id == id).firstOrNull;

  /// A new dua, at the top. Null if nothing was written.
  Future<MyDua?> add({required String title, required String text}) async {
    final clean = _clean(title, text);
    if (clean == null) return null;
    final dua = MyDua(id: 'd${ref.read(clockProvider)().microsecondsSinceEpoch}', title: clean.$1, text: clean.$2);
    return await _set([dua, ...state]) ? dua : null;
  }

  Future<bool> update(String id, {required String title, required String text}) async {
    final clean = _clean(title, text);
    if (clean == null) return false;
    return _set([
      for (final d in state)
        if (d.id == id) d.copyWith(title: clean.$1, text: clean.$2) else d,
    ]);
  }

  /// Removes [id]; returns where it was and what it was, for undo.
  Future<(int, MyDua)?> remove(String id) async {
    final index = state.indexWhere((d) => d.id == id);
    if (index < 0) return null;
    final dua = state[index];
    await _set([...state]..removeAt(index));
    return (index, dua);
  }

  /// Puts back what [remove] took.
  Future<void> restore((int, MyDua) removed) async {
    final (index, dua) = removed;
    if (byId(dua.id) != null) return;
    await _set([...state]..insert(index.clamp(0, state.length), dua));
  }

  /// The title and text trimmed and cut to their limits; null without text.
  static (String, String)? _clean(String title, String text) {
    final t = text.trim();
    if (t.isEmpty) return null;
    String cut(String s, int max) => s.length <= max ? s : s.substring(0, max);
    return (cut(title.trim(), MyDua.maxTitle), cut(t, MyDua.maxText));
  }

  Future<bool> _set(List<MyDua> duas) {
    state = List.unmodifiable(duas);
    return ref.read(myDuasStoreProvider).save(state);
  }
}
