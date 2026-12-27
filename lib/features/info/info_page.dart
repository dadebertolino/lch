import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_info.dart';

class InfoPage extends StatelessWidget {
  const InfoPage({super.key});

  /// Apre il link in un'altra app. Se non ce n'è una adatta (per esempio la
  /// posta), mostra l'indirizzo da copiare a mano.
  Future<void> _open(BuildContext context, Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      opened = false;
    }
    if (!opened) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Non riesco ad aprire '
            '${uri.scheme == 'mailto' ? uri.path : uri}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget section(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );

    Widget link(IconData icon, String title, String shown, Uri uri) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(shown),
      onTap: () => _open(context, uri),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Info')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(top: 16, bottom: 32),
          children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Image.asset(
                  'assets/branding/icon.png',
                  width: 96,
                  height: 96,
                  cacheWidth: 384,
                  excludeFromSemantics: true,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              appName,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            Text(
              'Versione $appVersion',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text(
                'Le tessere fedeltà pronte da mostrare in cassa e la lista '
                'della spesa, sempre con te. Gratuita e senza acquisti in-app.',
                textAlign: TextAlign.center,
              ),
            ),
            section('Privacy'),
            const ListTile(
              leading: Icon(Icons.phone_iphone),
              title: Text('Tessere e liste restano sul dispositivo'),
              subtitle: Text(
                'Escono solo se condividi una lista, o con il backup del '
                'telefono se lo hai attivato.',
              ),
            ),
            const ListTile(
              leading: Icon(Icons.visibility_off_outlined),
              title: Text('Nessun account, pubblicità o raccolta dati'),
            ),
            const ListTile(
              leading: Icon(Icons.photo_camera_outlined),
              title: Text('La fotocamera serve solo a leggere i codici'),
              subtitle: Text('Nessuna immagine viene salvata.'),
            ),
            section('Sviluppatore'),
            const ListTile(
              leading: Icon(Icons.person_outline),
              title: Text(appAuthor),
              subtitle: Text(
                'Realizza app gratuite, senza pubblicità e con il codice '
                'pubblico.',
              ),
            ),
            link(Icons.language, 'Sito', appWebsite.host, appWebsite),
            link(
              Icons.mail_outline,
              'Scrivimi',
              appContact,
              Uri(scheme: 'mailto', path: appContact),
            ),
            section('Codice e licenze'),
            link(
              Icons.code,
              'Codice pubblico',
              'Chiunque può verificare come funziona l\'app',
              appSourceCode,
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Licenze'),
              subtitle: const Text('$appName: $appLicense'),
              onTap: () => showLicensePage(
                context: context,
                applicationName: appName,
                applicationVersion: appVersion,
                applicationLegalese: '© 2026 Davide Bertolino\n$appLicense',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
