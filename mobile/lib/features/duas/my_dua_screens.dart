/// The user's own duas (PLAN.md §53.4): one to read, and the page where one
/// is written or changed.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../data/my_duas.dart';
import '../../l10n/l10n.dart';
import 'my_duas_controller.dart';

/// Arabic script anywhere in [text]: it is read right to left, in the
/// adhkar's Arabic type.
bool hasArabic(String text) => RegExp(r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]').hasMatch(text);

/// One of the user's duas, to read; edited or deleted from its bar.
class MyDuaScreen extends ConsumerWidget {
  const MyDuaScreen({super.key, required this.id});

  final String id;

  static Future<void> open(BuildContext context, String id) => Navigator.of(context).push(
        MaterialPageRoute<void>(settings: const RouteSettings(name: '/duas/mine'), builder: (_) => MyDuaScreen(id: id)),
      );

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(myDuasProvider.notifier);
    Navigator.of(context).pop();
    final removed = await controller.remove(id);
    if (removed == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(l.myDuaDeleted),
        action: SnackBarAction(label: l.undo, onPressed: () => controller.restore(removed)),
      ));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final dua = ref.watch(myDuasProvider).where((d) => d.id == id).firstOrNull;
    final arabic = dua != null && hasArabic(dua.text);
    return Scaffold(
      appBar: AppBar(
        title: Text(dua == null || dua.title.trim().isEmpty ? l.myDuas : dua.title.trim()),
        actions: [
          if (dua != null) ...[
            IconButton(
              tooltip: l.myDuaEditAction,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => MyDuaEditScreen.open(context, dua: dua),
            ),
            IconButton(
              tooltip: l.myDuaDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, ref),
            ),
          ],
        ],
      ),
      body: dua == null
          ? const SizedBox.shrink()
          : ListView(
              padding:
                  const EdgeInsets.fromLTRB(RubricSpace.gutter, RubricSpace.s6, RubricSpace.gutter, RubricSpace.s12),
              children: [
                SelectableText(
                  dua.text,
                  textDirection: arabic ? TextDirection.rtl : null,
                  textAlign: TextAlign.start,
                  style: arabic
                      ? RubricText.dhikr.copyWith(color: c.ink)
                      : RubricText.labelLg.copyWith(color: c.ink, fontWeight: FontWeight.w400, height: 1.6),
                ),
              ],
            ),
    );
  }
}

/// Writing a new dua ([dua] null) or changing one. Saved from the bar;
/// leaving with changes asks first.
class MyDuaEditScreen extends ConsumerStatefulWidget {
  const MyDuaEditScreen({super.key, this.dua});

  final MyDua? dua;

  /// Returns the dua saved, or null.
  static Future<MyDua?> open(BuildContext context, {MyDua? dua}) => Navigator.of(context).push(
        MaterialPageRoute<MyDua>(
          settings: const RouteSettings(name: '/duas/mine/edit'),
          builder: (_) => MyDuaEditScreen(dua: dua),
        ),
      );

  @override
  ConsumerState<MyDuaEditScreen> createState() => _MyDuaEditScreenState();
}

class _MyDuaEditScreenState extends ConsumerState<MyDuaEditScreen> {
  late final _title = TextEditingController(text: widget.dua?.title ?? '');
  late final _text = TextEditingController(text: widget.dua?.text ?? '');
  bool _saving = false;

  bool get _changed => _title.text != (widget.dua?.title ?? '') || _text.text != (widget.dua?.text ?? '');

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _text.text.trim().isEmpty) return;
    setState(() => _saving = true);
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final controller = ref.read(myDuasProvider.notifier);
    final existing = widget.dua;
    final MyDua? saved;
    if (existing == null) {
      saved = await controller.add(title: _title.text, text: _text.text);
    } else {
      saved = await controller.update(existing.id, title: _title.text, text: _text.text)
          ? controller.byId(existing.id)
          : null;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved == null) {
      messenger.showSnackBar(SnackBar(content: Text(l.myDuaNotSaved)));
      return;
    }
    navigator.pop(saved);
  }

  /// Leaving with changes: discard them, or stay.
  Future<bool> _confirmDiscard() async {
    final l = context.l10n;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.myDuaDiscardTitle),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.myDuaKeepEditing)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l.myDuaDiscard)),
        ],
      ),
    );
    return discard ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (!_changed || await _confirmDiscard()) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.dua == null ? l.myDuaNew : l.myDuaEdit),
          actions: [
            ListenableBuilder(
              listenable: _text,
              builder: (context, _) => TextButton(
                key: const ValueKey('my-dua-save'),
                onPressed: _text.text.trim().isEmpty || _saving ? null : _save,
                child: Text(l.myDuaSave),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(RubricSpace.gutter, RubricSpace.s4, RubricSpace.gutter, RubricSpace.s8),
          children: [
            TextField(
              key: const ValueKey('my-dua-title'),
              controller: _title,
              maxLength: MyDua.maxTitle,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(hintText: l.myDuaTitleHint),
            ),
            const SizedBox(height: RubricSpace.s2),
            ListenableBuilder(
              listenable: _text,
              builder: (context, _) => TextField(
                key: const ValueKey('my-dua-text'),
                controller: _text,
                autofocus: widget.dua == null,
                minLines: 6,
                maxLines: null,
                maxLength: MyDua.maxText,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                // Typed in Arabic: right to left as it is written.
                textDirection: hasArabic(_text.text) ? TextDirection.rtl : null,
                decoration: InputDecoration(hintText: l.myDuaTextHint),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
