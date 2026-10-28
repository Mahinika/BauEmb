# Packinventering (BauEmb)

Android-app för snabb inventering av packemballage från **Rajapack** och **Pacson**. Varje användare loggar in med e-post och lösenord. Katalog, målantal och inventering sparas på kontot i Cloud Firestore (EU, `europe-north1`) och finns kvar efter en ominstallation.

## Funktioner

- Artikellista med filter per leverantör
- Målantal per artikel (styck eller pall) med valfri omräkning styck/pall
- Kalkylarkslik lista med kolumner; inventering med fältet **Räknat** (Tab/Enter nedåt i kolumnen)
- Sök på namn eller artikelnr, filter per leverantör och **Att beställa**
- Produktlänk, kopiera artikelnr, anteckningar
- Importera katalog från JSON eller CSV (uppdaterar befintliga rader med samma leverantör + artikelnr)
- **Hämta info** vid ny artikel: välj leverantör, ange artikelnummer – appen fyller namn, länk och ev. styck/pall (kräver nätverk)
- **Hitta låda**: ange innermått som `200x200x200` – appen föreslår närmaste wellåda från Rajapack och Pacson (kräver nätverk; bygger på leverantörernas webbsidor)

### Hämta artikelinfo

1. Öppna **Ny artikel**
2. Välj **Rajapack** eller **Pacson**
3. Skriv **artikelnummer** och tryck **Hämta info**
4. Sätt **målantal** och spara

Rajapack använder samma Algolia-sök som webbshoppen. Pacson söker via `pacson.se/sokresultat`. Om leverantören blockerar trafik eller sidlayout ändras kan du fylla i fälten manuellt.

## Konto och delat lager

Varje person loggar in med eget konto. **Skapa lager** eller **Gå med** med inbjudningskod under första starten. Alla i samma lager ser samma katalog, inventering och beställningslista; ändringar synkas live.

**Kollegor:** ladda ner APK från [GitHub Releases](https://github.com/Mahinika/BauEmb/releases), skapa konto i appen och ange koden under **Mer → Team och kod**.

Första gången du uppdaterar från äldre versioner migreras din befintliga data automatiskt till ett nytt team som du äger.

Första starten visar inloggning. Skapa ett konto med e-post och ett lösenord på minst 8 tecken.

Logga ut tar bort kopian på telefonen efter att den skickats till lagret i molnet. Logga in igen med samma konto så hämtas datan tillbaka.

Firebase-projekt: `bauemb-pack`. Databasen heter `bauemb`.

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

## Ladda ner APK (Android)

Senaste release: **[Packinventering 1.0.2 (APK)](https://github.com/Mahinika/BauEmb/releases/download/v1.0.2/packinventering-1.0.2.apk)**  
Alla versioner: [GitHub Releases](https://github.com/Mahinika/BauEmb/releases)

Kopiera till telefonen och installera (tillåt installation från okända källor om det behövs).

### Uppdatering i appen

Vid start jämför appen din version med senaste [GitHub Release](https://github.com/Mahinika/BauEmb/releases). Om en nyare APK finns kan du trycka **Uppdatera** – appen laddar ner filen och öppnar Androids installationsdialog. Installera ovanpå den befintliga appen (avinstallera inte först). På Android 8+ kan du behöva tillåta att appen installerar uppdateringar under inställningarna för okända appar.

## Bygg APK lokalt

```bash
flutter build apk --release
```

APK-filen finns här: `build/app/outputs/flutter-apk/app-release.apk`

**Uppdatera utan att förlora data:** installera den nya APK **ovanpå** den befintliga appen. Avinstallera inte först — då försvinner lokal data som ännu inte har synkats till kontot. Logga in med samma e-post så hämtas katalogen från Firestore.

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

Menyn **Mer** → **Importera katalog** → välj `.json` eller `.csv`.

## Tester

```bash
flutter test
flutter analyze
```
