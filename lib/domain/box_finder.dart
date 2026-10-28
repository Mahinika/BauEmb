import 'box_dimensions.dart';
import 'supplier.dart';

enum BoxFitKind { exactFit, tooSmall }

class BoxFinderCandidate {
  BoxFinderCandidate({
    required this.supplier,
    required this.sku,
    required this.name,
    required this.productUrl,
    required this.dimensions,
    required this.fits,
    required this.score,
    this.fitKind = BoxFitKind.exactFit,
    this.unitPriceExVat,
    this.priceUnitLabel,
  });

  final Supplier supplier;
  final String sku;
  final String name;
  final String productUrl;
  final BoxDimensions dimensions;
  final bool fits;
  final int score;
  final BoxFitKind fitKind;
  final double? unitPriceExVat;
  final String? priceUnitLabel;

  BoxFinderCandidate copyWithPrice({
    double? unitPriceExVat,
    String? priceUnitLabel,
  }) {
    return BoxFinderCandidate(
      supplier: supplier,
      sku: sku,
      name: name,
      productUrl: productUrl,
      dimensions: dimensions,
      fits: fits,
      score: score,
      fitKind: fitKind,
      unitPriceExVat: unitPriceExVat ?? this.unitPriceExVat,
      priceUnitLabel: priceUnitLabel ?? this.priceUnitLabel,
    );
  }

  bool get isTooSmall => fitKind == BoxFitKind.tooSmall;
}

class BoxFinderSupplierResult {
  BoxFinderSupplierResult({
    required this.candidates,
    this.error,
  });

  final List<BoxFinderCandidate> candidates;
  final String? error;

  BoxFinderCandidate? get best => candidates.isEmpty ? null : candidates.first;
}

class BoxFinderSearchResult {
  BoxFinderSearchResult({
    required this.requested,
    required this.rajapack,
    required this.pacson,
  });

  final BoxDimensions requested;
  final BoxFinderSupplierResult rajapack;
  final BoxFinderSupplierResult pacson;

  BoxFinderCandidate? get overallBest {
    final all = [
      ...rajapack.candidates,
      ...pacson.candidates,
    ];
    if (all.isEmpty) return null;
    all.sort(_compareCandidates);
    return all.first;
  }
}

int _compareCandidates(BoxFinderCandidate a, BoxFinderCandidate b) {
  if (a.fits != b.fits) return a.fits ? -1 : 1;
  return a.score.compareTo(b.score);
}

/// Rankar kandidater mot önskat mått. Lägre [score] är bättre.
List<BoxFinderCandidate> rankBoxCandidates({
  required BoxDimensions requested,
  required List<BoxFinderCandidate> items,
  int limit = 5,
}) {
  final scored = <BoxFinderCandidate>[];
  for (final item in items) {
    final dims = item.dimensions;
    final evaluation = _evaluate(requested, dims);
    if (evaluation == null) continue;
    scored.add(
      BoxFinderCandidate(
        supplier: item.supplier,
        sku: item.sku,
        name: item.name,
        productUrl: item.productUrl,
        dimensions: dims,
        fits: evaluation.fits,
        score: evaluation.score,
        fitKind: evaluation.fits
            ? BoxFitKind.exactFit
            : BoxFitKind.tooSmall,
      ),
    );
  }
  scored.sort(_compareCandidates);
  return scored.take(limit).toList();
}

class _Eval {
  _Eval({required this.fits, required this.score});
  final bool fits;
  final int score;
}

_Eval? _evaluate(BoxDimensions need, BoxDimensions box) {
  final orientations = <(int, int)>[
    (box.lengthMm, box.widthMm),
    (box.widthMm, box.lengthMm),
  ];
  _Eval? best;

  for (final (bl, bw) in orientations) {
    final bh = box.fitHeightMm;
    final fitsBase = bl >= need.lengthMm && bw >= need.widthMm;
    final fitsHeight = need.heightMm <= bh &&
        (box.heightMinMm == null || need.heightMm >= box.heightMinMm!);
    final fits = fitsBase && fitsHeight;

    if (fits) {
      final vh = box.volumeHeightFor(need.heightMm);
      final boxVol = bl * bw * vh;
      final needVol = need.volumeMm3;
      final excess = boxVol - needVol;
      final eval = _Eval(fits: true, score: excess);
      if (best == null || !best.fits || eval.score < best.score) {
        best = eval;
      }
    } else {
      final deficit = (need.lengthMm - bl).clamp(0, 1 << 30) +
          (need.widthMm - bw).clamp(0, 1 << 30) +
          (need.heightMm - bh).clamp(0, 1 << 30);
      final eval = _Eval(fits: false, score: deficit);
      if (best == null || (!best.fits && eval.score < best.score)) {
        best = eval;
      }
    }
  }
  return best;
}
