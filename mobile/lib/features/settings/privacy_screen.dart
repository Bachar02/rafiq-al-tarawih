import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../l10n/l10n.dart';

/// The privacy policy inside the app, as Google Play asks. The same words as
/// the public page (docs/privacy/index.html): change both together.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static const url = 'https://bachar02.github.io/rafiq-privacy/';
  static const email = 'bouguerrabachar2@gmail.com';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final sections = [
      (l.privacyMicTitle, l.privacyMic),
      (l.privacyLocationTitle, l.privacyLocation),
      (l.privacyStoredTitle, l.privacyStored),
      (l.privacyBackupTitle, l.privacyBackup),
      (l.privacyPermissionsTitle, l.privacyPermissions),
      (l.privacyPlayTitle, l.privacyPlay),
      (l.privacyChildrenTitle, l.privacyChildren),
    ];
    Widget heading(String title) => Padding(
          padding: const EdgeInsets.only(top: RubricSpace.s6, bottom: RubricSpace.s2),
          child: Semantics(header: true, child: Text(title, style: text.titleMedium)),
        );
    // An address reads left to right in every language.
    Widget address(String value) => SelectableText(value, textDirection: TextDirection.ltr, style: text.bodyMedium);
    return Scaffold(
      appBar: AppBar(title: Text(l.privacyPolicy)),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(RubricSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.privacyEffective, style: text.bodySmall),
              const SizedBox(height: RubricSpace.s4),
              Text(l.privacyShort, style: text.bodyMedium),
              for (final (title, body) in sections) ...[heading(title), Text(body, style: text.bodyMedium)],
              heading(l.privacyContactTitle),
              address(email),
              const SizedBox(height: RubricSpace.s2),
              Text(l.privacyContact, style: text.bodyMedium),
              const SizedBox(height: RubricSpace.s3),
              Text(l.privacyOnline, style: text.bodyMedium),
              address(url),
            ],
          ),
        ),
      ),
    );
  }
}
