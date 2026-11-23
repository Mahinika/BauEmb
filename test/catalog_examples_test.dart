import 'package:bau_emb/domain/catalog_examples.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exempelraderna i seed-katalogen känns igen', () {
    expect(
      isExampleArticleName('Exempelkartong (byt till er artikel)'),
      isTrue,
    );
    expect(isExampleArticleName('Exempel emballage Pacson'), isTrue);
    expect(isExampleArticleName('  exempelkartong'), isTrue);
  });

  test('riktiga artiklar räknas inte som exempel', () {
    expect(isExampleArticleName('Kartong 400x300x200'), isFalse);
    expect(isExampleArticleName('Pallfilm 500 mm'), isFalse);
    expect(isExampleArticleName(''), isFalse);
  });
}
