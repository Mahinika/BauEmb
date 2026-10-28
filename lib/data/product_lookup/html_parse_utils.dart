import 'package:html/dom.dart';
import 'package:html/parser.dart' show parse;

import '../../domain/article_price.dart';

bool htmlLooksLikeBotBlock(String html) {
  final lower = html.toLowerCase();
  return lower.contains('radware bot manager') ||
      lower.contains('hcaptcha.com') ||
      lower.contains('captcha.perfdrive.com');
}

Document parseHtmlDocument(String html) => parse(html);

String? metaContent(Document doc, String property) {
  final el = doc.querySelector('meta[property="$property"]') ??
      doc.querySelector('meta[name="$property"]');
  return el?.attributes['content']?.trim();
}

int? parsePiecesPerPalletFromText(String text) {
  final patterns = [
    RegExp(r'pall\s*\(\s*(\d[\d\s]*)\s*\)', caseSensitive: false),
    RegExp(r'(\d[\d\s]*)\s*st\s*/\s*pall', caseSensitive: false),
    RegExp(r'(\d[\d\s]*)\s*st\s*per\s*pall', caseSensitive: false),
    RegExp(r'(\d[\d\s]*)\s*styck\s*per\s*pall', caseSensitive: false),
    RegExp(r'per\s*pall\s*\(?\s*(\d[\d\s]*)\s*\)?', caseSensitive: false),
    RegExp(r'pall,\s*(\d+)', caseSensitive: false),
    RegExp(r'(\d[\d\s]*)\s*st/pall', caseSensitive: false),
  ];
  for (final p in patterns) {
    final m = p.firstMatch(text);
    if (m != null) {
      final n = int.tryParse(m.group(1)!.replaceAll(' ', ''));
      if (n != null && n > 0) return n;
    }
  }
  return null;
}

/// Pacson `data-article-unitcodes="kg,1;rl,3;fp,15;pall,480;"`
int? parsePacsonUnitCodes(String? raw, {String unit = 'pall'}) {
  if (raw == null || raw.isEmpty) return null;
  for (final part in raw.split(';')) {
    final pieces = part.trim().split(',');
    if (pieces.length == 2 && pieces[0].trim().toLowerCase() == unit) {
      final qty = pieces[1].trim().replaceAll(RegExp(r'\s'), '');
      final asInt = int.tryParse(qty.split('.').first);
      if (asInt != null && asInt > 0) return asInt;
    }
  }
  return null;
}

String normalizeSkuKey(String sku) =>
    sku.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');

bool skuMatches(String a, String b) => normalizeSkuKey(a) == normalizeSkuKey(b);

double? parseDecimalPrice(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final normalized = raw.trim().replaceAll(' ', '').replaceAll(',', '.');
  final value = double.tryParse(normalized);
  if (value == null || value < 0) return null;
  return value;
}

/// Rajapack `PackagingLineLegacy`, t.ex. `per styck` → `/ st`.
String? rajapackPriceUnitLabel(String? packagingLineLegacy) {
  return canonicalPriceUnitSuffix(packagingLineLegacy);
}

/// Pacson `data-article-price` och ev. enhet från rabatt-/enhetsrad.
({double? price, String? unitLabel}) parsePacsonVariantPriceAttributes({
  required String? dataArticlePrice,
  String? discountPriceLine,
}) {
  final price = parseDecimalPrice(dataArticlePrice);
  String? unitLabel;
  final line = discountPriceLine?.trim();
  if (line != null && line.isNotEmpty) {
    final m = RegExp(
      r'kr\s*/\s*(\S+)',
      caseSensitive: false,
    ).firstMatch(line);
    if (m != null) {
      unitLabel = canonicalPriceUnitSuffix('/ ${m.group(1)!}');
    }
  }
  return (price: price, unitLabel: unitLabel);
}

String? parsePacsonDiscountPriceLine(Document doc) {
  final el = doc.querySelector('.product-detail__price-info.discount-price');
  return el?.text.trim();
}
