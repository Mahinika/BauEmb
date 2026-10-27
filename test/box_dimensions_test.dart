import 'package:bau_emb/domain/box_dimensions.dart';
import 'package:bau_emb/domain/box_finder.dart';
import 'package:bau_emb/domain/supplier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseDimensionQuery accepts common formats', () {
    expect(parseDimensionQuery('200x200x200')?.lengthMm, 200);
    expect(parseDimensionQuery('200 x 200 x 200')?.widthMm, 200);
    expect(parseDimensionQuery('200×200×200 mm')?.heightMm, 200);
    expect(parseDimensionQuery('abc'), isNull);
  });

  test('parseDimensionsFromText reads LxBxH and Raja titles', () {
    final a = parseDimensionsFromText(
      'CAS216 300 x 200 x 150 mm - Vita Låda',
    );
    expect(a?.lengthMm, 300);
    expect(a?.widthMm, 200);
    expect(a?.heightMm, 150);

    final b = parseDimensionsFromText(
      'Lådor L 300 x B 200 x H 170 mm',
    );
    expect(b?.heightMm, 170);
  });

  test('rankBoxCandidates prefers fitting box with least excess', () {
    const need = BoxDimensions(lengthMm: 200, widthMm: 200, heightMm: 200);
    final ranked = rankBoxCandidates(
      requested: need,
      items: [
        BoxFinderCandidate(
          supplier: Supplier.pacson,
          sku: 'A',
          name: 'Big',
          productUrl: 'https://pacson.se/a',
          dimensions: const BoxDimensions(
            lengthMm: 400,
            widthMm: 400,
            heightMm: 400,
          ),
          fits: false,
          score: 0,
        ),
        BoxFinderCandidate(
          supplier: Supplier.pacson,
          sku: 'B',
          name: 'Snug',
          productUrl: 'https://pacson.se/b',
          dimensions: const BoxDimensions(
            lengthMm: 210,
            widthMm: 210,
            heightMm: 210,
          ),
          fits: false,
          score: 0,
        ),
        BoxFinderCandidate(
          supplier: Supplier.pacson,
          sku: 'C',
          name: 'Small',
          productUrl: 'https://pacson.se/c',
          dimensions: const BoxDimensions(
            lengthMm: 150,
            widthMm: 150,
            heightMm: 150,
          ),
          fits: false,
          score: 0,
        ),
      ],
    );
    expect(ranked.first.sku, 'B');
    expect(ranked.first.fits, isTrue);
    expect(ranked.last.fits, isFalse);
  });
}
