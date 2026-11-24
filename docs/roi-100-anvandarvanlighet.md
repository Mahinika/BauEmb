# 100 största ROI-punkterna för användarvänlighet

Underlag för Packinventering (BauEmb), framtaget mot koden i `lib/` (version 1.0.19+20).

**ROI = nytta för användaren delat med insats.** Insatsen är grov: **S** = under en timme, **M** = några timmar, **L** = en dag eller mer. Ordningen inom varje grupp är ungefärlig prioritet; punkt 1–14 är de jag skulle ta först eftersom de märks i varje arbetspass och är billiga.

Utgångspunkt: appen används i handen, med handskar, i ett lager — varje extra tryck, varje otydlig rad och varje gång man måste stanna upp kostar tid. Punkterna är därför formulerade som *beteenden*, inte som skärmar.

---

## A. Listan och korten (1–20)

1. **Sökraden följer med vid scroll** — *S* — i dag scrollar sökfältet bort och man får dra upp till toppen för varje sökning.
2. ✅ **Dra ner för att synka** — *S* — pull-to-refresh med "Synkad 12:04" i samma rad; slipper menybesök.
3. **Statusrad i en rad överst** — *S* — "42 artiklar · 3 under mål · synkad 12:04" ger läget utan att läsa korten.
4. ✅ **Knapp för att ta bort exempelartiklarna** — *S* — `seed_catalog.json` har två "Exempel…"-rader som förvirrar vid första import.
5. ✅ **Relativ tid på senaste räkning** — *S* — "för 3 dagar sedan" läses snabbare än ett datum.
6. **Enheten alltid med i siffran** — *S* — "Mål 4 pall" ska stå som pall, inte som naken siffra.
7. **Långtryck på artikelnumret kopierar** — *S* — med kvittens, i stället för att gå in i detaljvyn.
8. **Snabbmeny på långtryck** — *M* — "Räkna · Ändra mål · Ändra hylla · Kopiera nr" i stället för att långtryck alltid startar räkning.
9. **Tomma lägen med åtgärdsknappar** — *S* — "Importera katalog", "Skapa artikel", "Rensa filter" direkt i tomrutan.
10. **Skeletons i stället för tom yta** — *S* — laddning känns kortare och man ser att något händer.
11. **Haptisk bekräftelse när ett antal sparats** — *S* — känns i handen att räkningen gick igenom.
12. **Ångra direkt i kvittensen efter snabbregistrering** — *S* — samma mönster som i inventeringen, i stället för att öppna historiken.
13. ✅ **Synkprick i appraden** — *S* — grön/gul/röd med text vid tryck; status utan meny.
14. **Senaste sökningarna som chips** — *M* — "h4" och liknande återkommer; ett tryck i stället för att skriva.
15. **Antal på filterchipsen** — *S* — "Att beställa (7)", "Under mål (3)" visar effekten innan man trycker.
16. **Sorteringen kommer ihåg sig** — *S* — vyvalet sparas redan i `syncMeta`; gör samma för sortering.
17. ✅ **"Rensa alla filter" när flera är aktiva** — *S* — i dag får man leta vilka chips som lyser.
18. ✅ **Stabil korthöjd** — *S* — reserverad plats för hylla/mål/avvikelse så listan inte hoppar när data kommer.
19. **Teckenstorlek 1,0 / 1,15 / 1,3** — *M* — läsbarhet på armlängd i lagerljus.
20. **Ikon utöver färg för avvikelse** — *M* — pil upp/ner + färg, så status funkar för färgblinda.

## B. Räkna i lagret (21–40)

21. ✅ **Räkna per hylla med rubriker** — *M* — "HYLLA 4 · 2 av 5 räknade" delar listan i avbetningsbara block.
22. ✅ **Hyllordning som sortering** — *S* — naturlig sortering (H2 före H10) så räkningen följer gången i lagret.
23. ✅ **"Klar med hyllan" → nästa hylla** — *S* — ett tryck i stället för att scrolla vidare.
24. **Förra räkningen som grå siffra i fältet** — *S* — man ser vad som ändras medan man skriver.
25. **Nästa rad automatiskt när fältet töms** — *M* — tangentbordet stannar uppe, ingen extra touch.
26. ✅ **"18 av 42 räknade" i verktygsfältet** — *S* — återstoden alltid synlig.
27. **Filtret "Endast denna hylla"** — *S* — räkna bara det man har framför sig.
28. **Snabbknappar +1 / +5 / +10** — *S* — pallvis räkning utan tangentbord.
29. **Förra inventeringens antal i räkningsvyn** — *S* — referens innan man skriver.
30. **Varning vid orimlig avvikelse** — *M* — "120 % över mål — rätt?" innan sparande.
31. **Raderade räkningar i papperskorgen** — *S* — samma återställning som för artiklar.
32. **Räknarens senaste fem räkningar med tidsstämpel** — *M* — spårbarhet utan historikskärm.
33. **"Räknad av Robert 12:04" i kortet** — *S* — vem gjorde vad när flera räknar.
34. **Konfliktvarning när två räknar samma artikel** — *M* — "Anna räknade 8 nyss" + välj.
35. **Pausa och återuppta inventering utan att lämna skärmen** — *S*.
36. **Kvittering när målet nås per artikel** — *S* — vibration/liten markering.
37. **Filtret "Räknade av mig"** — *S* — när flera delar på samma lager.
38. **Svep för att ta bort en räkning, med ångra** — *S*.
39. **Större −/+ på surfplatta** — *S* — samma ytor, men anpassade efter skärmen.
40. **Skrivskyddat läge för den som bara tittar** — *M* — roll i lagret i stället för full rättighet.

## C. Artiklar, katalog och import (41–58)

41. **Importera från klistrad text** — *M* — slippa filhantering på telefonen.
42. **Förhandsgranska importen som diff** — *M* — "12 nya, 3 ändrade, 1 raderad" innan man sparar.
43. **Kolumnmappning vid import** — *M* — leverantörernas filer ser olika ut.
44. **Streckkodsläsare som tangentbord** — *S* — handsläppta scannrar skriver i fokuserat fält; fokusera sökfältet automatiskt.
45. **Visa vilket fält sökningen träffade** — *S* — eget eller leverantörens artikelnummer.
46. **"Senast ändrad" på kortet** — *S* — syns vilka artiklar som är färska.
47. **Massändra mål för markerade artiklar** — *M*.
48. **Massändra hylla för markerade artiklar** — *M*.
49. **Sortera på namn, pris och mål** — *S* — komplement till hylla och "minst kvar".
50. **Pris per pall och per styck växelvis** — *S* — rätt jämförelse mot leverantörens prislista.
51. **När priset senast uppdaterades** — *S* — bygger förtroende för kalkylen.
52. **Varna när pris saknas på en artikel som ska beställas** — *S*.
53. **Leverantörslogga eller bild i kortet** — *M* — snabbare igenkänning än text.
54. **"Duplicera artikel"** — *S* — vanligaste startpunkten för en ny artikeln.
55. **Slå ihop dubbletter** — *M* — samma leverantörsnummer två gånger.
56. **Arkivera i stället för att radera** — *M* — udda emballage som återkommer.
57. **Egna etiketter på artiklar** — *L* — t.ex. kund eller avdelning.
58. **"Sök hos leverantören" när produktlänk saknas** — *S* — förifylld sök-URL.

## D. Beställning, prognos och leveranstid (59–72)

59. **"Beställ"-knapp direkt i kortet** — *S* — i stället för meny.
60. **Kollaps per leverantör i beställningslistan** — *S* — grupperingen finns; gör den ihopfällbar med summa i rubriken.
61. **Filtret "endast manuellt markerade"** — *S* — se bara det någon flaggat.
62. **"Om 3 dagar" bredvid leveransdagen** — *S* — `Beräknas ons 25 nov` blir lättare att planera mot.
63. **"Räcker till 12 dec"** — *S* — datum i stället för enbart veckor.
64. **Osäkerhetsflagga på prognosen** — *S* — "osäker: bara 1 mätning".
65. **Band: "beställ före 10:00 i dag"** — *S* — klockgränsen gjord till en handling.
66. **Beställningsförslag som CSV/PDF-fil** — *M* — för den som beställer i leverantörens portal.
67. **Summa ex moms och moms rad för rad** — *S* — ekonomin syns i vyn, inte i huvudet.
68. **Konsekvent avrundning av styckpris** — *S* — två decimaler överallt.
69. **Förbrukning per månad** — *S* — komplement till per vecka.
70. **Säsongsvarning** — *L* — prognos som tar hänsyn till historiska toppar.
71. **Påminnelse om inventering** — *M* — band i appen när det gått fyra veckor.
72. **Jämför två inventeringar som graf** — *M* — utöver dagens diff-lista.

## E. Team, konto och synk (73–85)

73. ✅ **Självläkning av medlemsrad** — *M* — `users/{uid}.teamId` finns men `teams/{teamId}/members/{uid}` saknas: skriv raden själv (reglerna tillåter det för ägaren) i stället för att låsa ute.
74. ✅ **Ägarfallback i reglerna** — *S* — `isTeamOwner(teamId)` där `isMember(teamId)` krävs, så ägaren aldrig kan låsas ute.
75. ✅ **Felbandet säger vad som nekades** — *M* — samling/sökväg + knapparna "Försök igen" och "Ange inbjudningskod".
76. **Skicka inbjudningskoden direkt** — *M* — dela kod via SMS/WhatsApp i stället för att läsa upp den.
77. **Medlemslista med roll och senast aktiv** — *S* — ägare/medlem och när personen senast synkade.
78. **"Hämta om från kontot"** — *M* — antal lokalt vs på kontot, med varsin knapp för ned/upp; löser "gammal lista" utan konsol.
79. **Automatisk outbox** — *L* — skicka misslyckade skrivningar själv i stället för att kräva "Försök igen".
80. **Molnikon per post** — *M* — liten markering i kortet när posten väntar på uppladdning.
81. **Byt lager utan att logga ut** — *S*.
82. **Lämna lager som medlem** — *S*.
83. **Byt lösenord i appen** — *M* — i dag hänvisas man till mejllänk (som kan fallera, se punkt 84).
84. **Egen återställningsskärm för lösenord** — *M* — ta emot `oobCode` och sätt nytt lösenord i appen i stället för Firebases webbsida.
85. **Utloggning visar antal osynkade ändringar** — *S* — varningen finns; gör antalet synligt.

## F. Onboarding, hjälp, tillgänglighet och kvalitet (86–100)

86. **Onboarding i tre steg** — *M* — importera katalog → sätt mål → starta inventering.
87. **"?" med kontextuell hjälp per skärm** — *M* — förklarar räkneläget, prognosen och leveranstiderna där de används.
88. **Tre tooltips första gången man räknar** — *M* — pekar ut fältet, +/‑ och "Nästa oräknade".
89. **Demoläge med exempeldata** — *M* — öva utan att röra den riktiga katalogen.
90. **"Vad är nytt" efter uppdatering** — *S* — release-notes finns redan i `github_release.dart`.
91. **Uppdateringsknapp med versionsinfo** — *S* — verifiera `app_update`-flödet och visa installerad version.
92. **Felsökningssida** — *M* — version, konto, lager, senaste synk, antal poster och "kopiera diagnos".
93. **Skärmläsaretiketter på alla ikonknappar** — *S* — flera ikoner saknar `tooltip`/`semanticLabel`.
94. **Fokusordning och tangentbord på surfplatta** — *M*.
95. **WCAG-kontroll av statusfärgerna** — *S* — kontrast i solljus är avgörande ute i lagret.
96. **Prestandamål för listan** — *M* — mät tid till första rad, sikta under 300 ms.
97. **Felrapport från appen** — *M* — "skicka diagnos" som skapar ett GitHub-issue.
98. **Engelska som andraspråk** — *L* — `strings_sv.dart` är 286 strängar; nya kollegor kanske inte läser svenska.
99. **Notis "dags att räkna"** — *L* — kräver notiskanal och schemaläggning.
100. **Kvalitetsgrind i CI** — *M* — integrationstest av räkningsflödet och golden-test av korten, så UX inte regredierar tyst.

---

## Rekommenderad första sprint

Om jag fick ta tio punkter först, för bästa nytta per timme:

**2, 5, 13, 17, 18** (listan känns färdig och ärlig) · **73, 74, 75** (ingen kan låsas ute igen) · **21, 22** (räkningen följer lagret).

Därefter: **3, 4, 14, 23, 78** — och punkt **100** så snart något av ovanstående är på plats, eftersom den skyddar resten.
