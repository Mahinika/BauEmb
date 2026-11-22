import '../strings_sv.dart';

/// Field limits that mirror `firestore.rules` (`isValidArticle`,
/// `isValidSession`).
///
/// A value that passes these checks is accepted by Firestore. A value that
/// does not pass is written locally (SQLite accepts anything) but rejected by
/// the server on every sync attempt, which leaves the phone and the team in
/// permanent disagreement. Keep the two definitions in step: if you change a
/// bound here, change it in `firestore.rules` too and add a rule test.
abstract final class ArticleLimits {
  static const skuMaxLength = 120;
  static const nameMaxLength = 300;
  static const notesMaxLength = 4000;
  static const urlMaxLength = 1000;
  static const priceUnitLabelMaxLength = 120;
  static const sessionNoteMaxLength = 2000;
  static const displayNameMaxLength = 120;

  static const double maxTargetQuantity = 10000000;
  static const double maxUnitPrice = 100000000;
  static const maxPiecesPerPallet = 1000000;
  static const maxSortOrder = 1000000;
  static const minSortOrder = -1000000;
}

/// Returns null when [value] is acceptable, otherwise a user facing message.
String? validateArticleName(String? value) {
  if (value == null || value.trim().isEmpty) return StringsSv.nameRequired;
  if (value.trim().length > ArticleLimits.nameMaxLength) {
    return StringsSv.tooLong(ArticleLimits.nameMaxLength);
  }
  return null;
}

String? validateArticleSku(String? value) {
  if (value == null || value.trim().isEmpty) return StringsSv.skuRequired;
  if (value.trim().length > ArticleLimits.skuMaxLength) {
    return StringsSv.tooLong(ArticleLimits.skuMaxLength);
  }
  return null;
}

String? validateNotes(String? value) {
  if (value == null) return null;
  if (value.trim().length > ArticleLimits.notesMaxLength) {
    return StringsSv.tooLong(ArticleLimits.notesMaxLength);
  }
  return null;
}

/// Empty is allowed (treated as "no link"); otherwise it must be http(s).
String? validateProductUrl(String? value) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) return null;
  if (trimmed.length > ArticleLimits.urlMaxLength) {
    return StringsSv.tooLong(ArticleLimits.urlMaxLength);
  }
  if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
    return StringsSv.invalidUrl;
  }
  return null;
}

String? validatePriceUnitLabel(String? value) {
  if (value == null) return null;
  if (value.trim().length > ArticleLimits.priceUnitLabelMaxLength) {
    return StringsSv.tooLong(ArticleLimits.priceUnitLabelMaxLength);
  }
  return null;
}

String? validateTargetQuantity(double? value) {
  if (value == null) return StringsSv.targetRequired;
  if (value < 0 || value > ArticleLimits.maxTargetQuantity) {
    return StringsSv.valueOutOfRange;
  }
  return null;
}

String? validateUnitPrice(double? value) {
  if (value == null) return null;
  if (value < 0 || value > ArticleLimits.maxUnitPrice) {
    return StringsSv.valueOutOfRange;
  }
  return null;
}

String? validatePiecesPerPallet(int? value) {
  if (value == null) return null;
  if (value <= 0 || value > ArticleLimits.maxPiecesPerPallet) {
    return StringsSv.valueOutOfRange;
  }
  return null;
}

String? validateSortOrder(int? value) {
  if (value == null) return null;
  if (value < ArticleLimits.minSortOrder ||
      value > ArticleLimits.maxSortOrder) {
    return StringsSv.valueOutOfRange;
  }
  return null;
}
