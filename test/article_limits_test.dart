import 'package:bau_emb/domain/article_limits.dart';
import 'package:flutter_test/flutter_test.dart';

/// These bounds mirror `firestore.rules`. A value that passes here but fails
/// there is written locally and rejected on every sync, so the two definitions
/// must not drift.
void main() {
  group('identifiers', () {
    test('sku is required and length limited', () {
      expect(validateArticleSku(''), isNotNull);
      expect(validateArticleSku(null), isNotNull);
      expect(validateArticleSku('A1'), isNull);
      expect(validateArticleSku('x' * ArticleLimits.skuMaxLength), isNull);
      expect(
        validateArticleSku('x' * (ArticleLimits.skuMaxLength + 1)),
        isNotNull,
      );
    });

    test('name is required and length limited', () {
      expect(validateArticleName('   '), isNotNull);
      expect(validateArticleName('Kartong'), isNull);
      expect(
        validateArticleName('x' * (ArticleLimits.nameMaxLength + 1)),
        isNotNull,
      );
    });

    test('notes are optional but length limited', () {
      expect(validateNotes(null), isNull);
      expect(validateNotes(''), isNull);
      expect(
        validateNotes('x' * (ArticleLimits.notesMaxLength + 1)),
        isNotNull,
      );
    });
  });

  group('product url', () {
    test('empty is allowed', () {
      expect(validateProductUrl(null), isNull);
      expect(validateProductUrl('  '), isNull);
    });

    test('requires an http(s) scheme', () {
      expect(validateProductUrl('https://www.rajapack.se/x'), isNull);
      expect(validateProductUrl('http://example.com'), isNull);
      expect(validateProductUrl('example.com'), isNotNull);
      expect(validateProductUrl('ftp://example.com'), isNotNull);
    });

    test('rejects links longer than the rule allows', () {
      final long = 'https://example.com/${'x' * ArticleLimits.urlMaxLength}';
      expect(validateProductUrl(long), isNotNull);
    });
  });

  group('numbers', () {
    test('target quantity stays inside the rule range', () {
      expect(validateTargetQuantity(0), isNull);
      expect(validateTargetQuantity(ArticleLimits.maxTargetQuantity), isNull);
      expect(
        validateTargetQuantity(ArticleLimits.maxTargetQuantity + 1),
        isNotNull,
      );
      expect(validateTargetQuantity(-1), isNotNull);
      expect(validateTargetQuantity(null), isNotNull);
    });

    test('price, pieces per pallet and sort order are range checked', () {
      expect(validateUnitPrice(null), isNull);
      expect(validateUnitPrice(0), isNull);
      expect(validateUnitPrice(ArticleLimits.maxUnitPrice), isNull);
      expect(validateUnitPrice(ArticleLimits.maxUnitPrice + 1), isNotNull);

      expect(validatePiecesPerPallet(null), isNull);
      expect(validatePiecesPerPallet(1), isNull);
      expect(validatePiecesPerPallet(0), isNotNull);
      expect(
        validatePiecesPerPallet(ArticleLimits.maxPiecesPerPallet + 1),
        isNotNull,
      );

      expect(validateSortOrder(ArticleLimits.minSortOrder), isNull);
      expect(validateSortOrder(ArticleLimits.maxSortOrder), isNull);
      expect(validateSortOrder(ArticleLimits.maxSortOrder + 1), isNotNull);
    });
  });
}
