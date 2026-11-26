abstract final class StringsSv {
  static const appTitle = 'Packinventering';
  static const allSuppliers = 'Alla leverantörer';
  static const filterAll = 'Alla';
  static const filterToOrder = 'Att beställa';
  static const searchArticles = 'Sök namn, artikelnr eller hylla';
  static const noSearchResults = 'Inga träffar';
  static const clearFilters = 'Rensa filter';
  static const needsOrderHint =
      'Lägg artikeln på beställningslistan utan ny inventering';
  static String couldNotOpenUrl(String url) => 'Kunde inte öppna: $url';
  static const errorPrefix = 'Fel: ';
  static const articleNotFound = 'Artikel hittades inte';
  static const backToOverview = 'Tillbaka till översikt';
  static const countedHint = '0';
  static const invent = 'Inventera';
  static const tabArticles = 'Artiklar';
  static const tabInventory = 'Inventera';
  static const tabOrder = 'Beställ';
  static const tabBoxFinder = 'Lådor';
  static const more = 'Mer';
  static const settingsTitle = 'Inställningar';
  static const settingsCatalog = 'Katalog';
  static const settingsInventory = 'Lager och historik';
  static const settingsAccount = 'Konto';
  static const viewCards = 'Visa som kort';
  static const viewTable = 'Visa som tabell';
  static const startInventoryIntro =
      'Räkna antal per artikel. Du kan pausa och fortsätta senare.';
  static String countedProgress(int counted, int total) =>
      '$counted av $total räknade';
  static String listSummary(int articles, int toOrder) =>
      '$articles artiklar · $toOrder att beställa';

  /// En rad som ger hela lagret på en blick. Delar som är noll utelämnas, så
  /// raden är kort när allt är som det ska.
  static String overviewSummary(int articles, int belowTarget, int orderNow) {
    final parts = <String>['$articles artiklar'];
    if (belowTarget > 0) parts.add('$belowTarget under mål');
    if (orderNow > 0) parts.add('$orderNow att beställa nu');
    return parts.join(' · ');
  }

  static const countPriorityTitle = 'Borde inventeras snart';
  static const countPriorityOrder = 'efter när lagret tar slut';
  static const countPriorityEmpty =
      'Ingen prognos än. Räkna två inventeringar så räknas förbrukningen ut '
      'och listan fylls.';
  static const countPriorityHint = 'Tryck på en rad för att räkna den först.';
  static const filterCountSoon = 'Borde inventeras';
  static String filterCountSoonWithCount(int count) =>
      '$filterCountSoon · $count';
  static const shelfOrderChip = 'Hyllordning';
  static const nextShelf = 'Nästa hylla';
  static String shelfJumpedTo(String shelf) => 'Hoppade till ${shelf.toUpperCase()}';
  static const shelfAllDone = 'Alla hyllor är klara';
  static String shelvesLeft(int shelves) =>
      shelves == 1 ? '1 hylla kvar' : '$shelves hyllor kvar';
  static String nextShelfWithCount(int shelves) => 'Nästa hylla · $shelves';
  static String daysLeftShort(int days) => days <= 0 ? 'slut' : '$days d';
  static String stockLeftLabel(String quantity) => '$quantity kvar';
  static const notCountedYet = 'Inte räknad än';
  static const importCatalog = 'Importera katalog';
  static const addArticle = 'Ny artikel';
  static const noArticles = 'Inga artiklar ännu';
  static const noArticlesHint =
      'Importera en JSON/CSV-katalog eller lägg till artiklar manuellt.';
  static const target = 'Mål';
  static const lastCount = 'Senaste räkning';
  static const latest = 'Senaste';
  static const counted = 'Räknat';
  static const deviation = 'Avvikelse';
  static const quantity = 'Antal';
  static const notCounted = 'Ej inventerad';
  static const openProductPage = 'Öppna produktsida';
  static const copySku = 'Kopiera artikelnr';
  static const skuCopied = 'Artikelnr kopierat';
  static const save = 'Spara';
  static const delete = 'Ta bort';
  static const cancel = 'Avbryt';
  static const ok = 'OK';
  static const finishInventory = 'Avsluta inventering';
  static const startInventory = 'Starta inventering';
  static const summary = 'Sammanfattning';
  static const deviations = 'Avvikelser';
  static const allOk = 'Alla artiklar matchar mål';
  static const activeSession = 'Pågående inventering';
  static const continueInventory = 'Fortsätt inventera';
  static const notes = 'Anteckningar';
  static const supplier = 'Leverantör';
  static const sku = 'Artikelnr';
  static const name = 'Namn';
  static const productUrl = 'Produkt-URL';
  static const unit = 'Inventeringsenhet';
  static const piecesPerPallet = 'Styck per pall';
  static String piecesPerPalletShort(int n) => '$n st/pall';
  static String piecesPerPalletFetched(int n) => 'Styck per pall: $n';
  static const piecesPerPalletNotFound =
      'Kunde inte hitta styck per pall för artikeln';
  static const fetchPiecesPerPallet = 'Hämta styck/pall';
  static const price = 'Pris';
  static const unitPriceExVat = 'Pris exkl. moms';
  static const priceUnitLabel = 'Prisenhet';
  static const priceUnitLabelHint = 't.ex. / st eller / kg';
  static String priceFetched(String formatted) => 'Pris: $formatted';
  static const priceNotFound = 'Kunde inte hitta pris för artikeln';
  static const fetchPrice = 'Hämta pris';
  static const refreshPricesTitle = 'Hämta priser';
  static const refreshPricesIntro =
      'Hämtar listpris exkl. moms från Rajapack och Pacson för artiklar som saknar pris.';
  static const refreshPricesAll = 'Hämta alla';
  static const refreshPricesCancel = 'Avbryt';
  static String refreshPricesProgress(int done, int total) => '$done av $total';
  static String refreshPricesSummary(int updated, int unchanged, int failed) =>
      'Uppdaterade: $updated · Oförändrade: $unchanged · Misslyckades: $failed';
  static const refreshPricesNone = 'Alla artiklar har redan pris';
  static const orderTotalExVat = 'Summa exkl. moms';
  static const lineTotal = 'Radsumma';
  static String orderPriceSkipped(int count) =>
      '$count rader utan summerbart pris';
  static const refreshPiecesPerPalletTitle = 'Uppdatera styck/pall';
  static const refreshPiecesPerPalletIntro =
      'Hämtar styck per pall från Rajapack och Pacson för artiklar som saknar värde.';
  static const refreshPiecesPerPalletAll = 'Uppdatera alla';
  static const refreshPiecesPerPalletCancel = 'Avbryt';
  static String refreshPiecesPerPalletProgress(int done, int total) =>
      '$done av $total';
  static String refreshPiecesPerPalletSummary(
    int updated,
    int unchanged,
    int failed,
  ) =>
      'Uppdaterade: $updated · Oförändrade: $unchanged · Misslyckades: $failed';
  static const refreshPiecesPerPalletNone =
      'Alla artiklar har redan styck per pall';
  static const targetQuantity = 'Målantal';
  static const sortOrder = 'Sortering (lagret)';
  static const importSuccess = 'Katalog importerad';
  static const importFailed = 'Import misslyckades';
  static const pickFile = 'Välj fil (JSON eller CSV)';
  static const fetchInfo = 'Hämta info';
  static const fetchingInfo = 'Hämtar…';
  static const fetchFailed =
      'Kunde inte hämta – kontrollera artikelnr eller fyll i manuellt';
  static const pickProduct = 'Välj artikel';
  static const pickProductHint = 'Flera träffar – välj rätt artikel';
  static const toOrder = 'Att beställa';
  static const orderThis = 'Beställ';
  static const markedManual = 'Markerad manuellt';
  static const markOrdered = 'Beställd';
  static const needsOrder = 'Behöver beställas';
  static const nothingToOrder = 'Inget att beställa';
  static const surplus = 'Överskott';
  static const signIn = 'Logga in';
  static const signUp = 'Skapa konto';
  static const signOut = 'Logga ut';
  static const signOutAnyway = 'Logga ut ändå';
  static const email = 'E-post';
  static const password = 'Lösenord';
  static const confirmPassword = 'Upprepa lösenord';
  static const forgotPassword = 'Glömt lösenord';
  static const sendReset = 'Skicka återställningslänk';
  static const resetSent =
      'Om kontot finns har vi skickat en länk för att välja ett nytt lösenord.';
  static const haveAccount = 'Har du redan ett konto? Logga in';
  static const needAccount = 'Nytt konto med e-post';
  static const authIntro =
      'Logga in så att katalogen och inventeringen finns kvar om appen installeras om.';
  static const passwordRequired = 'Ange lösenord.';
  static const passwordTooShort = 'Lösenordet måste ha minst 8 tecken.';
  static const editArticle = 'Redigera';
  static const deleteArticleConfirm = 'Ta bort artikeln permanent?';
  static const skuRequired = 'Artikelnr krävs';
  static const nameRequired = 'Namn krävs';
  static const editTarget = 'Ändra mål';
  static const targetSaved = 'Mål sparat';
  static const targetRequired = 'Mål krävs';
  static const invalidNumber = 'Ogiltigt tal';
  static const enterSkuFirst = 'Ange artikelnummer först';
  static const copyColumn = 'Kopiera';
  static const copyAllSkus = 'Kopiera alla artikelnr';
  static const skusCopied = 'Artikelnr kopierade';
  static const importBody =
      'Importera JSON eller CSV. Befintliga artiklar med samma leverantör och artikelnr uppdateras.';
  static const passwordMismatch = 'Lösenorden matchar inte.';
  static const emailRequired = 'Ange en e-postadress.';
  static const signOutTitle = 'Logga ut?';
  static const signOutBody =
      'Kopian på den här telefonen tas bort. När du loggar in igen hämtas datan från kontot.';
  static const signOutUnsynced =
      'Synken misslyckades. Om du loggar ut nu kan ändringar som bara finns på den här telefonen försvinna.';
  static const syncRestoreFailed =
      'Kunde inte hämta sparad data. Kontrollera nätverket och försök igen.';
  static const syncOffline =
      'Visar telefonens kopia. Ändringar synkas när nätet finns.';
  static const syncPending =
      'Ändringen finns på telefonen och synkas när nätet finns.';
  static const syncNow = 'Synka nu';
  static const syncSuccess = 'Synkad med kontot';
  static const syncSaveFailed = 'Kunde inte spara till kontot.';
  static const syncNoAccess =
      'Kontot har inte behörighet till lagret. Be ägaren om en ny inbjudningskod.';
  static const syncBeforeSignOutFailed =
      'Kunde inte skicka senaste ändringarna till kontot.';
  static const tryAgain = 'Försök igen';
  static const dismiss = 'Stäng';
  static const boxFinderTitle = 'Hitta låda';
  static const boxFinderHint = 't.ex. 200x200x200';
  static const boxFinderSearch = 'Sök mått';
  static const boxFinderSearching = 'Söker…';
  static const boxFinderBest = 'Bästa alternativ';
  static const boxFinderRajapack = 'Rajapack';
  static const boxFinderPacson = 'Pacson';
  static const boxFinderInCatalog = 'I katalogen';
  static const boxFinderTooSmall = 'För liten';
  static const boxFinderNoResults = 'Inga träffar för det måttet';
  static const boxFinderInvalidFormat =
      'Ange mått som LxBxH i mm, t.ex. 200x200x200';
  static const boxFinderRequested = 'Önskat innermått';
  static const updateAvailableTitle = 'Ny version finns';
  static String updateAvailableBody(String newVersion, String currentVersion) =>
      'Version $newVersion finns på GitHub. Du har $currentVersion installerad.';
  static const updateNow = 'Uppdatera';
  static const updateLater = 'Senare';
  static const updateDownloading = 'Laddar ner…';
  static const updateNeedInstallPermission =
      'Tillåt installation av appar från den här appen i inställningarna, tryck sedan Uppdatera igen.';
  static const updateInvalidDownload =
      'Nedladdningen verkar vara felaktig. Ladda ner APK från GitHub Releases i stället.';
  static const updateInstallFailed =
      'Kunde inte starta installationen. Försök igen eller ladda ner APK från GitHub Releases.';
  static const defaultTeamName = 'Packlager';
  static const authRequiredForTeam = 'Logga in för att hantera lagret.';
  static const teamSetupTitle = 'Delat lager';
  static const teamSetupIntro =
      'Skapa ett lager för er grupp eller gå med med en kod från en kollega.';
  static const teamCreate = 'Skapa';
  static const teamJoin = 'Gå med';
  static const teamName = 'Lagrets namn';
  static const teamJoinCode = 'Inbjudningskod';
  static const teamCreateAction = 'Skapa lager';
  static const teamJoinAction = 'Gå med i lager';
  static const teamJoinShort = 'Ange kod';
  static const teamJoined = 'Du är med i lagret.';
  static const teamTitle = 'Team';
  static const teamMissing = 'Inget lager valt';
  static const teamInviteHint =
      'Dela koden med kollegor som ska se samma katalog och inventering.';
  static const teamCodeCopied = 'Kod kopierad';
  static const teamRotateCode = 'Byt inbjudningskod';
  static const teamMembers = 'Medlemmar';
  static const teamOwner = 'Ägare';
  static const teamRemoveMemberTitle = 'Ta bort medlem?';
  static const teamRemoveMemberBody =
      'Personen kan inte längre se lagret. En ny inbjudningskod skapas automatiskt, så den gamla koden slutar gälla.';
  static const teamMemberRemoved = 'Medlem borttagen. Ny inbjudningskod skapad.';
  static const teamMenu = 'Team och kod';
  static const historyTitle = 'Inventeringshistorik';
  static const historyEmpty = 'Inga avslutade inventeringar ännu';
  static const trashTitle = 'Papperskorg';
  static const trashEmpty = 'Papperskorgen är tom';
  static const trashEmptyBody =
      'Borttagna artiklar och räkningar sparas här i 30 dagar (de 50 senaste) '
      'så att du kan ångra dig.';
  static const trashRestore = 'Återställ';
  static const trashArticlesTitle = 'Artiklar';
  static const trashLinesTitle = 'Borttagna räkningar';
  static const trashLineClosed = 'Inventeringen är avslutad';
  static String trashLineCount(int count) =>
      count == 1 ? '1 räkning' : '$count räkningar';
  static String trashLineRestored(String name) => '$name: räkningen återställd';
  static const trashClear = 'Töm';
  static const trashClearTitle = 'Töm papperskorgen?';
  static const trashClearBody =
      'Artiklarna kan inte återställas efteråt. Inventeringshistoriken påverkas inte.';
  static const trashCleared = 'Papperskorgen tömd';
  static String trashRestored(String name) => '$name återställd';
  static String trashDeletedAt(String time) => 'raderad $time';
  static String trashCount(int count) =>
      count == 1 ? '1 artikel' : '$count artiklar';
  static const compareShare = 'Dela jämförelse';
  static const compareShareFailed = 'Kunde inte skapa filen';
  static const compareCsvName = 'Artikel';
  static const compareCsvSku = 'SKU';
  static const compareCsvBefore = 'Före';
  static const compareCsvAfter = 'Efter';
  static const compareCsvDelta = 'Skillnad';
  static const retentionAction = 'Rensa gamla';
  static const retentionTitle = 'Rensa gamla inventeringar?';
  static const retentionConfirm = 'Rensa';
  static String retentionBody(int count, int months) => count == 1
      ? '1 inventering äldre än $months månader tas bort tillsammans med sina '
          'räkningar. Det går inte att ångra.'
      : '$count inventeringar äldre än $months månader tas bort tillsammans '
          'med sina räkningar. Det går inte att ångra.';
  static String retentionNothing(int months) =>
      'Inga inventeringar äldre än $months månader';
  static String retentionDone(int count) =>
      count == 1 ? '1 inventering rensad' : '$count inventeringar rensade';
  static const compareTitle = 'Jämför inventeringar';
  static const compareBefore = 'Före';
  static const compareAfter = 'Efter';
  static const compareEmpty = 'Inga skillnader mellan inventeringarna';
  static const compareNeedsTwo =
      'Det behövs minst två avslutade inventeringar';
  static const compareSameSelection = 'Välj två olika inventeringar';
  static const compareNew = 'Inte räknad förut';
  static const compareRemoved = 'Räknades inte nu';
  static String compareChanged(int count) => count == 1
      ? '1 artikel ändrades'
      : '$count artiklar ändrades';
  static String compareRow(String before, String after) => '$before → $after';
  static String historyLine(int counted, int underTarget) =>
      '$counted räknade · $underTarget under mål';
  static const exportBackup = 'Exportera backup (JSON)';
  static const exportBackupDone = 'Backup delad';
  static const sortLowestFirst = 'Minst kvar först';
  static const locationTitle = 'Hyllplats';
  static const locationLabel = 'Hylla';
  static const checkingLegacy = 'Söker igenom gamla appen…';
  static const settingsMaintenance = 'Underhåll';
  static const removeExamplesHint =
      'Exempelrader som följde med när lagret var tomt.';
  static const removeLegacyHint =
      'Rader som kopierades in från appens tidigare version.';
  static const orderExplainer =
      'Listan räknas fram ur lager, mål och ledtid – den är ingen varukorg. '
      'Vill du beställa något annat sätter du manuell beställning på artikeln.';
  static const locationHint = 't.ex. Hylla 4';
  static const editLocation = 'Redigera hylla';
  static const locationSaved = 'Hyllplats sparad';
  static const locationCleared = 'Hyllplats borttagen';
  static const quickCountTitle = 'Räkna artikel';
  static const clear = 'Rensa';
  static const filterUncounted = 'Ej räknade';
  static const filterBelowTarget = 'Under mål';
  static const finishInventoryUncountedTitle = 'Oräknade artiklar';
  static const finishInventoryUncountedBody =
      'Det finns artiklar utan räknat värde. Avsluta inventeringen ändå?';
  static const finishAnyway = 'Avsluta ändå';
  static const cancelInventory = 'Avbryt inventering';
  static const cancelInventoryConfirmTitle = 'Avbryt inventering?';
  static const cancelInventoryConfirmBody =
      'Pågående räkningar sparas inte. Du kan starta en ny inventering senare.';
  static const finishInventoryEmptyTitle = 'Inga räkningar';
  static const finishInventoryEmptyBody =
      'Du måste räkna minst en artikel, eller avbryta inventeringen utan att spara.';
  static const searchArticlesLabel = 'Sök artiklar';
  static const increaseCount = 'Öka antal';
  static const decreaseCount = 'Minska antal';
  static const editArticleAction = 'Redigera artikel';
  static const reorderArticles = 'Ändra hyllordning';
  static const reorderDone = 'Ordning sparad';
  static const sameAsLastCount = 'Samma som förra';
  static const nextUncounted = 'Nästa oräknade';
  static const allCounted = 'Alla artiklar i vyn är räknade';
  static String countSaved(String name, String quantity) =>
      '$name: $quantity räknat';
  static String countCleared(String name) => '$name: räkning borttagen';
  static String lastSynced(String time) => 'Senast synkat $time';
  static String pendingWrites(int count) => count == 1
      ? '1 ändring väntar på nät'
      : '$count ändringar väntar på nät';
  static String pendingDeletes(int count) => count == 1
      ? '1 radering väntar på uppkoppling'
      : '$count raderingar väntar på uppkoppling';
  static const syncStatusTooltip = 'Synkstatus';
  static const syncNever = 'Inte synkad än';
  static const clearAllFilters = 'Rensa alla filter';
  static const shelfNoLocation = 'Utan hylla';
  static String shelfCounted(int counted, int total) =>
      '$counted av $total räknade';
  static const pullToRefreshHint = 'Dra ner för att synka';
  static const onTheWay = 'På väg';
  static String orderSupplierCount(int count) =>
      count == 1 ? '1 artikel' : '$count artiklar';
  static String orderedByLabel(String name, String date) =>
      'Beställd av $name · $date';
  static String deliveryExpected(String date) => 'Beräknas $date';
  static const shareOrder = 'Dela beställning';
  static const shareSummary = 'Dela sammanfattning';
  static const otherSupplier = 'Övrigt';
  static const shareOrderPerSupplier = 'Dela per leverantör';
  static String weeksOfCoverLabel(int weeks) => 'Räcker ca $weeks v';
  static String usagePerDayLabel(String quantity) => '$quantity per dag';
  static String daysOfCoverLabel(int days) =>
      days == 1 ? 'Räcker 1 dag' : 'Räcker $days dagar';
  static String restockOrderNow(int daysLeft) => daysLeft <= 0
      ? 'Beställ nu – lagret är slut'
      : 'Beställ nu – tar slut om '
          '${daysLeft == 1 ? '1 dag' : '$daysLeft dagar'}';
  static String restockOrderBy(String date) => 'Beställ senast $date';
  static String restockLeadTime(String lead, int cutoffHour) =>
      'Leveranstid $lead · beställ före '
      '${cutoffHour.toString().padLeft(2, '0')}:00';
  static String restockDelivery(String date) => 'Tidigaste leverans $date';
  static const filterOrderNow = 'Beställ nu';
  static const decrease = 'Minska';
  static const increase = 'Öka';
  static const leadTimesTitle = 'Leveranstider';
  static const leadTimesNote =
      'Räknat i arbetsdagar. Beställningar som läggs efter klockgränsen går '
      'iväg nästa arbetsdag.';
  static const leadTimeDaysLabel = 'Leveranstid';
  static const leadTimeCutoffLabel = 'Klockgräns';
  static const leadTimeReset = 'Återställ standard';
  static const leadTimeResetDone = 'Standardvärden återställda';
  static const leadTimeSaved = 'Leveranstid sparad';
  static String leadTimeDays(int days) =>
      days == 1 ? '1 arbetsdag' : '$days arbetsdagar';
  static String leadTimeCutoff(int hour) =>
      '${hour.toString().padLeft(2, '0')}:00';
  static const forecastOrderTitle = 'Beställ nu';
  static const forecastOrderEmpty = 'Inget behöver beställas nu';
  static String forecastOrderCount(int count) => count == 1
      ? '1 artikel behöver beställas nu'
      : '$count artiklar behöver beställas nu';
  static String forecastOrderCover(int days) =>
      'Förslag: $days dagars täckning plus leveranstid.';
  static String forecastSuggested(String quantity) => 'Föreslås $quantity';
  static String filterOrderNowWithCount(int count) =>
      '$filterOrderNow · $count';
  static const suggestTargetFromUsage = 'Föreslå mål (8 v)';
  static const suggestTargetNeedsHistory =
      'Behöver minst två inventeringar med minskande saldo.';
  static const articleHistory = 'Historik';
  static const articleHistoryEmpty =
      'Ingen avslutad inventering för artikeln ännu.';
  static const consumptionTitle = 'Förbrukning';
  static const consumptionUnknown =
      'Förbrukning räknas ut när minst två inventeringar är avslutade.';
  static const suggestTargetNoData =
      'Underlag saknas – det behövs minst två avslutade inventeringar.';
  static String suggestTargetApplied(String target) =>
      'Mål satt till $target. Tryck Spara för att spara.';
  static String consumptionPerWeekLabel(double value) =>
      'Förbrukning ca ${value.toStringAsFixed(1)} / vecka';
  static const undo = 'Ångra';
  static const articleDeleted = 'Artikel borttagen';
  static String articleDeletedName(String name) => '$name borttagen';
  static const reorderHint = 'Dra för att sortera som i lagret';
  static const colleaguesReadmeHint =
      'Kollegor: ladda ner APK, skapa konto och ange inbjudningskoden.';

  // Inloggning och konto
  static const authInvalidEmail = 'Ogiltig e-postadress.';
  static const authUserDisabled = 'Kontot är avstängt.';
  static const authTooManyRequests =
      'För många försök. Vänta en stund och prova igen.';
  static const authNetwork = 'Ingen nätverksanslutning.';
  static const authEmailSignInDisabled =
      'E-postinloggning är inte aktiverad.';
  static const authWrongCredentials = 'Fel e-post eller lösenord.';
  static const authEmailInUse =
      'Det finns redan ett konto med den e-postadressen.';
  static const authWeakPassword =
      'Lösenordet är för svagt. Använd minst 8 tecken.';
  static const authSignUpFailed = 'Kunde inte skapa kontot.';

  // Team
  // Exempelkatalogen
  static const removeExamples = 'Ta bort exempelartiklar';
  static const removeExamplesNone = 'Inga exempelartiklar kvar.';
  static const removeLegacy = 'Ta bort artiklar från gamla appen';
  static const removeLegacyNone =
      'Inga artiklar från gamla appen hittades – listan är redan ren.';
  static String removeLegacyConfirm(int count) =>
      '$count artiklar kommer från appens tidigare version. De tas bort ur '
      'listan och hamnar i papperskorgen, där de kan återställas i 30 dagar.';
  static String removeLegacyDone(int count) =>
      count == 1
          ? '1 gammal artikel borttagen'
          : '$count gamla artiklar borttagna';
  static const removeLegacyNeedsLogin =
      'Logga in för att kunna ta bort artiklar från gamla appen.';
  static String removeExamplesConfirm(int count) =>
      'Ta bort $count exempelartiklar? De hamnar i papperskorgen och går att '
      'återställa i 30 dagar.';
  static String removeExamplesDone(int count) =>
      'Tog bort $count exempelartiklar.';

  static const teamJoinInvalidCode =
      'Ogiltig kod. Kontrollera koden och försök igen.';
  static const teamJoinNoAccess =
      'Kunde inte gå med i lagret. Be ägaren om en ny inbjudningskod.';
  static const teamCreateFailed =
      'Kunde inte skapa lagret. Kontrollera nätverket och försök igen.';
  static const teamNotFound = 'Lagret finns inte längre.';
  static const teamOwnerOnlyCode = 'Endast ägaren kan byta kod.';
  static const teamOwnerOnlyRemove = 'Endast ägaren kan ta bort medlemmar.';
  static const teamOwnerCannotRemoveSelf =
      'Du kan inte ta bort dig själv som ägare.';
  static const teamCodeRotated = 'Ny inbjudningskod skapad.';

  // Artikelvalidering (samma gränser som i firestore.rules)
  static String tooLong(int max) => 'Högst $max tecken.';
  static const invalidUrl = 'Ange en länk som börjar med http:// eller https://';
  static const valueOutOfRange = 'Värdet är utanför tillåtet intervall.';
  static const priceNotSavedLocally = 'Priset sparades inte lokalt.';
}
