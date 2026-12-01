import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'home_shell.dart';
import '../l10n/l10n.dart';
import 'providers.dart';
import 'theme.dart';

class RafiqApp extends ConsumerStatefulWidget {
  const RafiqApp({super.key});

  @override
  ConsumerState<RafiqApp> createState() => _RafiqAppState();
}

class _RafiqAppState extends ConsumerState<RafiqApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    // Dates in the Arabic interface use the digits the rest of it uses
    // (0–9, as in 2:255 and page numbers), not ٠–٩ mixed in beside them.
    DateFormat.useNativeDigitsByDefaultFor('ar', false);
    WidgetsBinding.instance.addObserver(this);
    // The play build: the speech model comes from Google Play right after
    // the install; a download that stalled is resumed at every launch.
    ref.read(modelPackProvider)?.resumeIfStalled();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The phone's language changed: "System" follows it.
  @override
  void didChangeLocales(List<Locale>? locales) => ref.invalidate(appLocaleProvider);

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(settingsProvider.select((s) => s.themeMode));
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: ref.watch(appLocaleProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomeShell(),
    );
  }
}
