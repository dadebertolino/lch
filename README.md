<img src="assets/branding/icon.png" width="96" alt="Icona di LCH: due tessere sovrapposte con un codice a barre">

# LCH

**Tessere fedeltà pronte da mostrare in cassa e lista della spesa, nella stessa app.**
Codice pubblico e app gratuita. Uso commerciale vietato ([PolyForm Noncommercial 1.0.0](LICENSE.md)).

*Loyalty cards ready for the checkout and a shopping list, in one app. Free, source-available, commercial use prohibited. Fully offline: no account, no ads, no data collection. Interface in Italian.*

> L'app è in sviluppo e non è ancora sugli store.

## Funzionalità

### Tessere

- **Aggiunta con la fotocamera o a mano**: legge i codici a barre e i codici 2D più diffusi (EAN, UPC, Code 128, Code 39, ITF, Codabar, DataBar, QR, PDF417, Aztec, Data Matrix). Se scrivi il numero, l'app propone il tipo di codice e mostra l'anteprima.
- **Pronta per la cassa**: codice a tutta larghezza, nero su bianco anche con il tema scuro, luminosità al massimo e schermo sempre acceso.
- **Elenco ordinato**: colori, note, preferite in cima e ricerca quando le tessere sono almeno otto.

### Lista della spesa

- **Catalogo italiano già pronto**: si cerca, si sfoglia per categoria o si scrive un prodotto nuovo, che l'app ricorda per le volte successive.
- **Divisa per categoria**: i prodotti presi scendono in fondo, sotto "Nel carrello". A fine spesa si tolgono, o si rimettono tutti da prendere per riusare la lista.
- **Inizia spesa**: al supermercato la lista passa a righe grandi, con lo schermo sempre acceso e il conto dei prodotti presi.
- **Una nota libera** per ogni lista.
- **Più liste**, per esempio una per il supermercato e una per la ferramenta.
- **Condivisione come testo**, con l'app che preferisci. È una copia: le modifiche successive non si sincronizzano.

## Privacy

- **Nessun account, nessuna pubblicità, nessuna raccolta dati.** L'app non si collega a Internet: su Android la versione pubblicata non ha nemmeno il permesso per farlo.
- **Tessere e liste restano sul dispositivo**, in un database locale. Ne escono solo se condividi una lista, o con il backup del telefono (iCloud o Google) se è attivo.
- **La fotocamera serve solo a leggere i codici**: nessuna immagine viene salvata. È l'unico permesso richiesto.
- **Si può verificare**: a ogni modifica, [`tool/check_denylist.sh`](tool/check_denylist.sh) blocca la build se tra le dipendenze compare un pacchetto noto di tracciamento o pubblicità.

I link nella pagina Info (sito, email, GitHub) si aprono in altre app, solo quando li tocchi.

## Sviluppo

Serve Flutter 3.50 o successivo. L'app funziona da Android 7.0 e iOS 15.

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Per iOS, apri `ios/Runner.xcworkspace` e imposta il tuo team di firma. La build Android di release è ancora firmata con la chiave di debug: va bene per le prove, non per Google Play.

```
lib/
  core/          tema, colori delle tessere, dati dell'app
  data/          database sqflite, archivio di tessere e liste
  domain/        modelli di tessere, liste e catalogo prodotti
  features/
    cards/       elenco, scansione, modifica e visualizzazione in cassa
    shopping/    lista della spesa, aggiunta e modifica dei prodotti
    info/        pagina Info
```

Quando cambi la versione in `pubspec.yaml`, aggiorna anche `lib/core/app_info.dart`: un test controlla che coincidano.

Per rigenerare l'icona (serve Google Chrome):

```bash
python3 tool/build_icon.py
dart run flutter_launcher_icons
git checkout ios/Runner.xcodeproj   # il generatore ne altera un valore
```

## Segnalazioni

Una cassa non legge una tessera, o lo scanner non la riconosce? Apri una [issue](https://github.com/dadebertolino/lch/issues) indicando il tipo di codice. Non pubblicare il numero o la foto della tessera.

## Licenza e autore

© 2026 Prof. Davide Bertolino, licenza [PolyForm Noncommercial 1.0.0](LICENSE.md).
Contatti: info@davidebertolino.it · [davidebertolino.it](https://davidebertolino.it)
