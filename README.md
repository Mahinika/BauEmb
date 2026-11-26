# Packinventering (BauEmb)

Android-app för snabb inventering av packemballage från **Rajapack** och **Pacson**. Varje användare loggar in med e-post och lösenord. Katalog, målantal och inventering sparas på kontot i Cloud Firestore (EU, `europe-north1`) och finns kvar efter en ominstallation.

## Hämta APK till telefonen

Varje push till `master` bygger en ny release-APK (`.github/workflows/apk.yml`). Filen heter `packinventering-<version>.apk` och ligger under **Releases** här i repot — öppna senaste releasen i telefonens webbläsare och tryck på APK-filen. Samma fil finns även som byggartefakt under **Actions → APK**.

## Funktioner

- Artikellista med filter per leverantör
- Målantal per artikel (styck eller pall) med valfri omräkning styck/pall
- Kalkylarkslik lista med kolumner; inventering med fältet **Räknat** (Tab/Enter nedåt i kolumnen)
- Räkneläget är byggt för telefon i handen: 48 dp träffytor för **−/+**, tryck var som helst på raden för att hoppa till räkningsfältet, **Nästa oräknade**, ångra senaste räkningen och filter för **Ej räknade** / **Under mål**
- Sök på namn eller artikelnr, filter per leverantör och **Att beställa**
- Produktlänk, kopiera artikelnr, anteckningar
- Artikelvyn visar **förbrukning per vecka**, **Räcker ca X v** och de senaste räkningarna (kräver minst två avslutade inventeringar)
- **Förbrukningsprognos**: förbrukning per dag, hur många dagar lagret räcker och **beställ senast vilken dag** – med leverantörens leveranstid och klockgräns (Rajapack 2 arbetsdagar, Pacson 4, beställning före 10:00), samt filtret **Beställ nu** i artikellistan
- **Inställbara leveranstider**: leveranstid i arbetsdagar och klockgräns per leverantör, ändras under menyn → *Leveranstider* och slår igenom direkt i prognosen. **Förslag på beställningsmängd** (`Föreslås 1 600 st`) i artikeldetaljen och i bandet *Beställ nu* överst i inventeringssammanfattningen
- **Kortvy på telefon**: artikellistan och inventeringen visas som kort (en artikel per rad, allt synligt utan scroll i sidled) med 48 dp-knappar för antal, avvikelse i färg och text. Knappen i appraden växlar till kalkylarksvyn — på surfplatta är tabellen standard
- **Beställningslistan som kort** på telefon: en rad per artikel med `Beställ 1 600 st`, artikelnr, radsumma och två 48 dp-knappar (kopiera artikelnr, *Beställd*), grupperad per leverantör med antal och summa per grupp
- **Verktygsfältet i inventeringen fälls ihop** när listan scrollas, så att fler artiklar syns; vyvalet kort/tabell sparas lokalt i `syncMeta` och håller mellan starter
- **Sammanfattningen är en enda lista**: prognosbandet överst, *Att beställa* och *Överskott* som kort med samma summor och knappar (*Kopiera artikelnr*, *Beställd*) som i beställningsfliken — inga halva skärmar med var sin scroll
- **Räkna direkt i artikellistan**: när en inventering pågår får varje artikelkort en knapp (och långtryck) som öppnar snabbregistrering med −/+, mål och förra räkningen, och skriver till inventeringen direkt
- **Leveransdag på "På väg"**: när en artikel är beställd visas `Beräknas ons 25 nov`, uträknat med leverantörens leveranstid, klockgränsen och arbetsdagar
- **Kedjeräkning**: snabbregistreringen i artikellistan sparar och hoppar automatiskt till nästa oräknade artikel, så en hel hylla kan räknas utan att plattan stängs
- **Inställningar**: katalog, lager, historik och konto samlade på en skärm — appraden har bara vyval och en menyikon
- **Ärlig synkstatus**: misslyckade skrivningar räknas och visas som `3 ändringar väntar på nät` med *Försök igen*, i stället för att tigas ihjäl
- **Dela sammanfattningen** från en inventering: färdig text grupperad per leverantör med räknat, mål och beställningsmängd
- **Hyllplats i sökningen**: anteckningens första rad visas som hyllplats i korten och går att söka på kortform (`h4` hittar "Hylla 4", `g2` hittar "Gång 2"); sökningen struntar i å/ä/ö och skiljer inte på versaler
- **Sortering "Minst kvar först"** i artikellistan och inventeringen: lägst räknat antal överst, aldrig räknade artiklar sist
- **Ändra mål direkt i listan**: tryck på `Mål …` i artikelkortet och skriv det nya målet — samma rad som hyllplatsen, ingen omväg via artikeldetaljen. Komma eller punkt som decimaltecken och mellanslag i talet går bra
- **Redigera hyllplats direkt i listan**: tryck på hyllplatsen i artikelkortet (eller knappen i artikeldetaljen) och skriv den nya — bara hyllplatsraden byts ut, resten av anteckningen behålls
- **Automatisk APK vid varje merge**: GitHub Actions bygger och publicerar en release med APK, så telefonen kan uppdateras utan att bygga lokalt
- **Lagret lagar sig själv**: pekar kontot på ett lager där medlemsraden saknas (vanligt efter en avbruten migrering) skriver appen tillbaka raden åt lagrets ägare, och reglerna släpper in ägaren även utan medlemsrad — ingen kan låsas ute ur sitt eget lager
- **Felbandet säger vad som nekades**: synkfelet visar vilken samling reglerna stoppade (`teams/<id>/sessionTombstones`) och erbjuder *Ange kod* direkt i bandet, så en ny inbjudningskod kan anges utan att lämna listan
- **Ta bort exempelartiklarna** under Mer → *Ta bort exempelartiklar*: rensar raderna från exempelkatalogen via papperskorgen, så bara lagrets egna artiklar syns
- **Korten har fast höjd**: två rader namn och en rad avvikelse reserveras alltid, så listan inte hoppar när man scrollar förbi långa namn
- **Verktygsraden fälls ihop** när listan scrollas nedåt, så att fler artiklar syns på en telefon; sökfält och filter kommer tillbaka när man drar upp
- **Filtren i prioritetsordning**: "Borde inventeras · N" och "Beställ nu · N" ligger först i raddan, leverantörsvalet sist (Alla visas bara när ett annat val gjorts)
- **Hylla som kolumn** i artikeltabellen, så det går att se var varan står utan att öppna den
- **Rätt tomtillstånd**: ett filter som inte ger några träffar visar "Inga träffar" med väg tillbaka, aldrig "importera katalog"
- **Lugnare räkning**: kvitteringen i nederkanten visas bara när ett värde rensas, inte vid varje sparad siffra
- **Underhåll** egen sektion längst ner i inställningarna med förklarande underrubriker, och genomsökningen av gamla appen visar att den arbetar
- **Filter för "Borde inventeras"** i artikellistan: visar bara artiklar vars lager tar slut inom två veckor, med antal i chipet
- **Hyllordning som sortering** i inventeringen: naturlig sortering (`H2` före `H10`) så räkningen följer gången i lagret, och **Nästa hylla** hoppar till första oräknade på nästa hylla – `3 hyllor kvar` står i verktygsfältet
- **Fast signeringsnyckel**: `android/app/release-signing.jks` checkas in i det privata repot och används av varje bygge, så en ny version installeras rakt över den gamla i stället för att nekas. Bygget kontrollerar APK:ns certifikat efteråt och faller om nyckeln inte stämmer. **Nyckeln får aldrig bytas eller raderas** – då krävs avinstallation på telefonen igen
- **Städning av gamla appens artiklar**: Mer → *Ta bort artiklar från gamla appen* tar bort rader som kom med från den tidigare versionens `users/{uid}/articles`, via papperskorgen. Tombstonen hindrar migreringen från att lägga tillbaka dem vid nästa inloggning
- **Borde inventeras snart**: inventeringsfliken visar, innan inventeringen startar, artiklarna sorterade efter **när lagret tar slut** — `2 d` i rött när det är akut, `7 d` i gult, annars grått — med hyllplats och kvarvarande antal. Ett tryck startar inventeringen direkt på den artikeln
- **Översiktsrad i artikellistan**: `42 artiklar · 3 under mål · 5 att beställa nu` — hela lagret på en rad, och delar som är noll utelämnas så raden är kort när allt är som det ska
- **Räkna hylla för hylla**: inventeringslistan delas in i hyllblock med rubriken `HYLLA 4 · 2 av 5 räknade`, så lagret kan betas av i den ordning man går
- **Dra ner för att synka**: artikellistan laddas om med ett svep, med kvittens – samma väg som bandets *Synka nu*
- **Synkpricken i appraden**: grön när allt är uppe på servern, gul när inget synkats än, röd när raderingar väntar – tryck för samma status i text
- **Rensa alla filter** dyker upp i chip-raden när fler än ett filter är aktivt, så listan går att få tillbaka till allt
- **Relativ tid på räkningarna**: artikelvyn visar `i dag`, `i går` och `för 3 dagar sedan` i stället för datum
- **Papperskorg**: borttagna artiklar *och räkningar* sparas lokalt i 30 dagar (de 50 senaste), går att återställa – och radering erbjuder **Ångra** direkt i kvittensen
- **Rensa gamla inventeringar** i historiken: avslutade inventeringar äldre än 12 månader tas bort med sina räkningar, efter bekräftelse
- **Dela inventeringsjämförelsen** som CSV (`;`-avgränsad, UTF-8 med BOM) direkt från jämförelsevyn
- Ärlig synkrad på startsidan: **Senast synkat 14:32** och **N raderingar väntar på uppkoppling** – tryck för att synka direkt
- **Jämför inventeringar** i historiken: välj två tillfällen och se bara artiklarna som ändrades, största ändringen först
- Raderade varor och rader som tas bort utan täckning ligger kvar i en kö och skickas när uppkopplingen är tillbaka – de kan inte längre "återuppstå" från servern
- **Föreslå mål (8 v)** i artikelmallen räknar fram ett mål utifrån historiken – inget sparas förrän du trycker Spara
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

Senaste release: **[Packinventering 1.0.3 (APK)](https://github.com/Mahinika/BauEmb/releases/download/v1.0.3/packinventering-1.0.3.apk)**  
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

Svenska alias stöds (t.ex. `leverantör`, `artikelnr`, `mål`). Excel-filer med UTF-8 BOM, citattecken och radbrytningar i fält fungerar.

Importerade rader valideras mot samma gränser som Firestore-reglerna (`lib/domain/article_limits.dart`): namn ≤ 300 tecken, artikelnr ≤ 120, anteckningar ≤ 4000, `productUrl` måste börja med `http://` eller `https://`. En rad som bryter mot dem hoppas över med ett felmeddelande i stället för att sparas lokalt och sedan aldrig kunna synkas.

### I appen

Menyn **Mer** → **Importera katalog** → välj `.json` eller `.csv`.

## Tester

```bash
flutter analyze
flutter test
```

### Regler för Firestore

Reglerna i `firestore.rules` testas mot Firestore-emulatorn:

```bash
cd firestore-tests
npm ci
npx firebase-tools emulators:exec --only firestore --project bauemb-rules-test "npm test"
```

Testerna täcker både enskilda skrivningar och de sekvenser appen faktiskt gör (skapa lager, gå med i lager, migrera gamla dokument). Reglerna är den enda gränsen mellan lagren, så en ny skrivning i `CloudSync` eller `TeamRepository` bör åtföljas av ett testfall här.

CI (`.github/workflows/ci.yml`) kör `flutter analyze`, `flutter test` och regel­testerna vid varje push och pull request.

## Säkerhet och behörigheter

All data ligger under `teams/{teamId}` och varje regel kräver att den inloggade användaren finns i `teams/{teamId}/members/{uid}`.

- **Inbjudningskod**: 8 tecken ur `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`, ungefär 10¹² kombinationer. Koden är hemlig men aldrig utgången i sig; den byts när ägaren trycker **Byt inbjudningskod** och automatiskt när en medlem tas bort, så en borttagen person inte kan gå med igen med den gamla koden.
- **Läsning av `teams/{id}`** är endast tillåten för medlemmar. Appen slår därför upp lagret via `joinCodes/{kod}` och skapar medlemsdokumentet först; regeln kontrollerar koden server-side. Läs inte `teams/{id}` innan användaren är medlem — det ger `permission-denied`.
- **Skrivordning**: reglerna använder `exists()` / `get()`, som utvärderas mot redan committad data. Därför skriver `TeamRepository` lagerdokument → medlem → inbjudningskod → användarprofil i sekvens i stället för i en batch. Behåll den ordningen.
- **Adminåtgärder** (byta kod, ta bort medlem) kräver att anroparen är `ownerUid`.

Kvar att göra innan appen används av fler än det egna teamet: slå på **App Check** (Play Integrity) i Firebase-konsolen, kräv verifierad e-post i reglerna och lägg till utgångsdatum på inbjudningskoder.

## Synkmodell

- Lokalt: SQLite (drift). Molnet: Firestore under `teams/{teamId}`.
- Varje rad har `updatedAt`. Vid konflikt vinner den nyare tidsstämpeln; tider inom 1,5 s räknas som samma ögonblick (`lib/data/sync/merge_choice.dart`).
- Raderingar är **tombstones** (`tombstones/{articleId}`, `lineTombstones/{lineId}`, `sessionTombstones/{sessionId}`) och vinner över äldre kopior, så en radering på en telefon sprider sig till de andra i stället för att raden kommer tillbaka.
- Raderade artiklar och räkningar sparas dessutom lokalt i papperskorgen (30 dagar, max 50 poster) så ett feltryck går att ångra utan att molnet behöver skrivas om.
- Tidsstämplar sätts av telefonen. En telefon med fel klocka kan därför vinna eller förlora felaktigt — reglerna tillåter som mest en dag in i framtiden.
- Realtidssynk körs med Firestore-lyssnare; appen hämtar också om allt när den återupptas (`TeamGate`) och via **Mer → Synka nu**.
- Räknefältet i inventeringen debouncas (450 ms) och skrivningarna serialiseras, så en snabb inmatning ger en skrivning per artikel i stället för en per tangenttryckning.
- `lib/data/sync/cloud_doc_mapping.dart` översätter mellan databasrader och Firestore-dokument. Lägger du till ett fält måste det finnas i drift-tabellen, i mappningen **och** i `isValidArticle`/`isValidSession`/`isValidLine`; `test/cloud_doc_mapping_test.dart` kontrollerar nyckeluppsättningen.

## Driftsätt regler

```bash
firebase deploy --only firestore:rules --project bauemb-pack
```

`firebase.json` pekar på databasen `bauemb` i `europe-north1`. Reglerna är versionshanterade och testas i CI — ändra dem aldrig direkt i konsolen.

## Backup och återställning

**Mer → Exportera backup (JSON)** skapar en fil med `articles`, `sessions` och `lines` och delar den som en fil (inte som text).

Viktigt: appens import läser bara `articles`. Inventeringshistoriken i `sessions`/`lines` finns i filen för extern bearbetning men kan inte importeras tillbaka i appen ännu. Katalogen kan alltid återskapas från molnet genom att logga in igen.

## Kända begränsningar

- En medlem kan inte lämna ett lager själv, och ägaren kan inte lämna eller överlåta lagret. Bara ägaren kan ta bort andra medlemmar. Att lämna kräver en ändring i både regler och klient (användarprofilen måste kunna pekas om).
- APK-uppdateringen kontrollerar att filen hämtas från rätt GitHub-väg, är komplett och är ett zip/APK-paket. Den kontrollerar inte signatur eller SHA-256 — lägg till `package:crypto` och jämför release-tillgångens `digest` om du vill stänga det hålet.
- Typsnitten hämtas från Google Fonts vid start (`GoogleFonts.config.allowRuntimeFetching`), vilket kräver nät första gången. Bunta typsnitten i `assets/` om appen ska se likadan ut helt offline.
- `flutter analyze` körs i CI men `dart format` kontrolleras inte ännu.

## Release

1. Höj `version:` i `pubspec.yaml` (både namn och build-nummer).
2. Uppdatera `docs`-avsnitten ovan om beteendet ändrats.
3. `flutter analyze && flutter test` (och regeltesterna om `firestore.rules` ändrats).
4. `firebase deploy --only firestore:rules --project bauemb-pack` **innan** "Rensa gamla inventeringar" används – funktionen skriver till `sessionTombstones`, som är ny i reglerna.
4. `flutter build apk --release`
5. Publicera releasen på GitHub med taggen `v<version>` och en `.apk`-tillgång. Appen letar efter första `.apk`-tillgången i `releases/latest` och jämför taggen med installerad version, så taggen måste matcha `pubspec.yaml`.
6. Signera med samma nyckel som tidigare — annars kan Android inte installera uppdateringen ovanpå den befintliga appen.
