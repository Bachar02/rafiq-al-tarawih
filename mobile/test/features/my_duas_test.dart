/// The user's own duas (PLAN.md §53.4): written, read, changed, deleted and
/// put back; kept on the phone and in its backups.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/data/backup.dart';
import 'package:rafiq/data/my_duas.dart';
import 'package:rafiq/features/duas/my_dua_screens.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

void main() {
  late Harness h;

  Future<void> launch(WidgetTester tester, [Map<String, Object> prefs = const {}]) async {
    h = await Harness.create(prefs: {'taraweeh_intro_seen': true, ...prefs});
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
    await tester.pumpAndSettle();
    await tapNav(tester, 'More');
    await tester.tap(find.text('Duas'));
    await tester.pumpAndSettle();
  }

  List<MyDua> stored() => MyDuasStore(h.prefs).load();

  Future<void> write(WidgetTester tester, {String title = '', required String text}) async {
    await tester.tap(find.byKey(const ValueKey('my-dua-add')));
    await tester.pumpAndSettle();
    expect(find.text('New dua'), findsOneWidget);
    if (title.isNotEmpty) await tester.enterText(find.byKey(const ValueKey('my-dua-title')), title);
    await tester.enterText(find.byKey(const ValueKey('my-dua-text')), text);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('my-dua-save')));
    await tester.pumpAndSettle();
  }

  testWidgets('none yet: the row says what it is; written, it is listed first and kept', (tester) async {
    await launch(tester);
    expect(find.text('MY DUAS'), findsOneWidget);
    expect(find.text('BY PURPOSE'), findsOneWidget);
    expect(find.text('In your own words, kept on this phone'), findsOneWidget);

    // Nothing written: nothing to save.
    await tester.tap(find.byKey(const ValueKey('my-dua-add')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextButton>(find.byKey(const ValueKey('my-dua-save'))).onPressed, isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await write(tester, title: 'For my parents', text: 'O Allah, have mercy on them.');
    expect(find.text('For my parents'), findsOneWidget, reason: 'listed by its title');
    expect(find.text('In your own words, kept on this phone'), findsNothing);
    await write(tester, text: 'For my exams\nand for patience');
    expect(find.text('For my exams'), findsOneWidget, reason: 'no title: its first line');
    expect([for (final d in stored()) d.heading], ['For my exams', 'For my parents'], reason: 'the newest first');
  });

  testWidgets('read, changed, deleted, and put back', (tester) async {
    await launch(tester, {
      MyDuasStore.key: jsonEncode({
        'v': 1,
        'duas': [
          {'id': 'a', 'title': 'For my parents', 'text': 'O Allah, have mercy on them.'},
        ],
      }),
    });
    await tester.tap(find.text('For my parents'));
    await tester.pumpAndSettle();
    expect(find.byType(MyDuaScreen), findsOneWidget);
    expect(find.text('O Allah, have mercy on them.'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit dua'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('my-dua-text')), 'O Allah, have mercy on them both.');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('my-dua-save')));
    await tester.pumpAndSettle();
    expect(find.text('O Allah, have mercy on them both.'), findsOneWidget, reason: 'back on the dua, changed');
    expect(stored().single.text, 'O Allah, have mercy on them both.');

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Dua deleted'), findsOneWidget);
    expect(find.text('For my parents'), findsNothing);
    expect(stored(), isEmpty);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('For my parents'), findsOneWidget);
    expect(stored().single.id, 'a');
  });

  testWidgets('leaving with changes asks first; kept editing, or discarded', (tester) async {
    await launch(tester);
    await tester.tap(find.byKey(const ValueKey('my-dua-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('my-dua-text')), 'Something');
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard your changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('New dua'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('MY DUAS'), findsOneWidget);
    expect(stored(), isEmpty);
  });

  testWidgets('written in Arabic: read right to left in the Arabic type', (tester) async {
    await launch(tester);
    await write(tester, text: 'اللهم اغفر لي');
    await tester.tap(find.text('اللهم اغفر لي'));
    await tester.pumpAndSettle();
    final text = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(text.textDirection, TextDirection.rtl);
    expect(hasArabic('For my parents'), isFalse);
  });

  test('a backup carries them; an unreadable record is kept aside before a write', () async {
    final h = await Harness.create(prefs: {MyDuasStore.key: '{"v":1,"duas":[{"id":"a","title":"","text":"x"}]}'});
    expect(Backup.capture(h.prefs, DateTime(2026, 12, 28)).values, contains(MyDuasStore.key));

    final broken = await Harness.create(prefs: {MyDuasStore.key: 'not json'});
    final store = MyDuasStore(broken.prefs);
    expect(store.load(), isEmpty);
    await store.save(const [MyDua(id: 'b', title: '', text: 'y')]);
    final aside = broken.prefs.getKeys().where((k) => k.startsWith('${MyDuasStore.key}.unreadable.'));
    expect(aside, hasLength(1));
    expect(broken.prefs.getString(aside.single), 'not json');
    expect(MyDuasStore(broken.prefs).load().single.text, 'y');
  });
}
