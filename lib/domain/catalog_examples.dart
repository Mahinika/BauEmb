/// Rader i den inbyggda exempelkatalogen (`assets/seed_catalog.json`) börjar
/// med "Exempel", t.ex. "Exempelkartong (byt till er artikel)". De finns bara
/// för att en tom app ska visa hur en artikel ser ut, och blir i vägen när
/// lagret importerar sin riktiga katalog.
library;

const _examplePrefix = 'exempel';

bool isExampleArticleName(String name) {
  return name.trim().toLowerCase().startsWith(_examplePrefix);
}
