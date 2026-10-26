# Packinventering (BauEmb)

Android-app för snabb inventering av packemballage från **Rajapack** och **Pacson**. All data lagras lokalt på telefonen.

## Funktioner

- Artikellista med filter per leverantör
- Målantal per artikel (styck eller pall) med valfri omräkning styck/pall
- Inventeringsläge med +/- och sammanfattning av avvikelser
- Produktlänk, kopiera artikelnr, anteckningar
- Importera katalog från JSON eller CSV (uppdaterar befintliga rader med samma leverantör + artikelnr)

## Kom igång (utveckling)

```bash
flutter pub get
dart run build_runner build
flutter run
```

Efter ändringar i `lib/data/database/database.dart`:

```bash
dart run build_runner build
```

## Bygg APK (installera på egen telefon)

```bash
flutter build apk --release
```

APK-filen finns här:

`build/app/outputs/flutter-apk/app-release.apk`

Kopiera till telefonen och installera (tillåt installation från okända källor om det behövs).

## Uppdatera artikelkatalog

### Första start

Om databasen är tom laddas [`assets/seed_catalog.json`](assets/seed_catalog.json) automatiskt. Byt ut exemplen mot era riktiga artiklar i filen **eller** importera en fil i appen.

### JSON-format

```json
[
  {
    "supplier": "rajapack",
    "sku": "ART123",
    "name": "Kartong 30x20",
    "productUrl": "https://www.rajapack.se/...",
    "unit": "pallet",
    "piecesPerPallet": 240,
    "targetQuantity": 2,
    "sortOrder": 10,
    "notes": "Hylla A"
  }
]
```

`supplier`: `rajapack` eller `pacson`  
`unit`: `piece` / `pallet` (även `st`, `pall`)

### CSV-format

Semicolon eller komma. Obligatoriska kolumner: `supplier`, `sku`, `name`. Rekommenderat: `unit`, `targetQuantity`, `piecesPerPallet`, `productUrl`, `sortOrder`, `notes`.

Svenska alias stöds (t.ex. `leverantör`, `artikelnr`, `mål`).

### I appen

Menyn **Importera katalog** (ikon uppe till höger) → välj `.json` eller `.csv`.

## Tester

```bash
flutter test
flutter analyze
```
