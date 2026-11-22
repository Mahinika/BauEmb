import 'package:flutter/material.dart';

import '../../theme/bauhaus_chrome.dart';
import '../../theme/bauhaus_theme.dart';
import '../../domain/inventory_status.dart';
import '../../theme/stock_status_ui.dart';

class SheetColumn {
  const SheetColumn({
    required this.label,
    required this.width,
    this.align = TextAlign.left,
  });

  final String label;
  final double width;
  final TextAlign align;
}

/// Kalkylark: fryst första kolumn, rubrikrad som stannar vid lodrät scroll,
/// och övriga kolumner som scrollar i sidled tillsammans med rubriken.
class SheetTable extends StatefulWidget {
  const SheetTable({
    super.key,
    required this.rowCount,
    required this.frozenLabel,
    required this.frozenWidth,
    required this.columns,
    required this.frozenCell,
    required this.cellBuilder,
    this.onRowTap,
    this.rowHeight = 56,
    this.bottomPadding = 8,
    this.rowStatus,
    this.scrollToRow,
  });

  final int rowCount;
  final String frozenLabel;
  final double frozenWidth;
  final List<SheetColumn> columns;
  final Widget Function(BuildContext context, int row) frozenCell;
  final Widget Function(BuildContext context, int row, int column) cellBuilder;
  final void Function(int row)? onRowTap;
  final double rowHeight;
  final double bottomPadding;
  /// Returnerar status för vänsterkant; null eller [StockStatus.unknown] = ingen kant.
  final StockStatus? Function(int row)? rowStatus;

  /// Sätt ett radindex för att scrolla listan dit. Behövs när fokus ska flyttas
  /// till en rad som ännu inte är byggd (t.ex. "Nästa oräknade").
  final ValueNotifier<int?>? scrollToRow;

  @override
  State<SheetTable> createState() => _SheetTableState();
}

class _SheetTableState extends State<SheetTable> {
  final _verticalFrozen = ScrollController();
  final _verticalBody = ScrollController();
  final _horizontalHeader = ScrollController();
  final _horizontalBody = ScrollController();
  var _syncing = false;

  static const _headerHeight = 40.0;

  @override
  void initState() {
    super.initState();
    widget.scrollToRow?.addListener(_handleScrollToRow);
    _verticalFrozen.addListener(() => _follow(_verticalFrozen, _verticalBody));
    _verticalBody.addListener(() => _follow(_verticalBody, _verticalFrozen));
    _horizontalHeader.addListener(
      () => _follow(_horizontalHeader, _horizontalBody),
    );
    _horizontalBody.addListener(
      () => _follow(_horizontalBody, _horizontalHeader),
    );
  }

  void _follow(ScrollController from, ScrollController to) {
    if (_syncing || !from.hasClients || !to.hasClients) return;
    final target = from.offset.clamp(
      to.position.minScrollExtent,
      to.position.maxScrollExtent,
    );
    if ((to.offset - target).abs() < 0.5) return;
    _syncing = true;
    to.jumpTo(target);
    _syncing = false;
  }

  void _handleScrollToRow() {
    final row = widget.scrollToRow?.value;
    if (row == null || row < 0 || !_verticalBody.hasClients) return;
    final target = (row * widget.rowHeight).clamp(
      _verticalBody.position.minScrollExtent,
      _verticalBody.position.maxScrollExtent,
    );
    _verticalBody.animateTo(
      target,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    widget.scrollToRow?.removeListener(_handleScrollToRow);
    _verticalFrozen.dispose();
    _verticalBody.dispose();
    _horizontalHeader.dispose();
    _horizontalBody.dispose();
    super.dispose();
  }

  TextStyle _headerStyle(BuildContext context) {
    return Theme.of(context).textTheme.labelMedium!.copyWith(
          color: BauhausColors.ink,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        );
  }

  @override
  Widget build(BuildContext context) {
    final line = Theme.of(context).dividerColor;
    final restWidth = widget.columns.fold<double>(
      0,
      (sum, column) => sum + column.width,
    );
    final headerStyle = _headerStyle(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: line),
      ),
      child: Column(
        children: [
          const BauhausTopStripe(),
          DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: BauhausColors.ink, width: 1),
              ),
            ),
            child: Row(
              children: [
                _cell(
                  width: widget.frozenWidth,
                  height: _headerHeight,
                  color: BauhausColors.canvas,
                  line: line,
                  freezeEdge: true,
                  accent: null,
                  child: Text(
                    widget.frozenLabel.toUpperCase(),
                    style: headerStyle,
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _horizontalHeader,
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final column in widget.columns)
                          _cell(
                            width: column.width,
                            height: _headerHeight,
                            color: BauhausColors.canvas,
                            line: line,
                            align: column.align,
                            accent: null,
                            child: Text(
                              column.label.toUpperCase(),
                              style: headerStyle,
                              textAlign: column.align,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: widget.frozenWidth,
                  child: ListView.builder(
                    controller: _verticalFrozen,
                    primary: false,
                    padding: EdgeInsets.only(bottom: widget.bottomPadding),
                    itemExtent: widget.rowHeight,
                    itemCount: widget.rowCount,
                    itemBuilder: (context, row) {
                      return _cell(
                        width: widget.frozenWidth,
                        height: widget.rowHeight,
                        color: _rowColor(row),
                        line: line,
                        freezeEdge: true,
                        accent: _accentForRow(row),
                        onTap: widget.onRowTap == null
                            ? null
                            : () => widget.onRowTap!(row),
                        child: widget.frozenCell(context, row),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _horizontalBody,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: restWidth,
                      child: ListView.builder(
                        controller: _verticalBody,
                        primary: false,
                        padding: EdgeInsets.only(bottom: widget.bottomPadding),
                        itemExtent: widget.rowHeight,
                        itemCount: widget.rowCount,
                        itemBuilder: (context, row) {
                          return Row(
                            children: [
                              for (var col = 0;
                                  col < widget.columns.length;
                                  col++)
                                _cell(
                                  width: widget.columns[col].width,
                                  height: widget.rowHeight,
                                  color: _rowColor(row),
                                  line: line,
                                  align: widget.columns[col].align,
                                  accent: null,
                                  onTap: widget.onRowTap == null
                                      ? null
                                      : () => widget.onRowTap!(row),
                                  child:
                                      widget.cellBuilder(context, row, col),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color? _accentForRow(int row) {
    if (widget.rowStatus == null) return null;
    final status = widget.rowStatus!(row);
    if (status == null || status == StockStatus.unknown) return null;
    return stockStatusColor(status);
  }

  Color _rowColor(int row) {
    return row.isEven ? Colors.white : BauhausColors.canvas;
  }

  Widget _cell({
    required double width,
    required double height,
    required Color color,
    required Color line,
    required Widget child,
    bool freezeEdge = false,
    TextAlign align = TextAlign.left,
    VoidCallback? onTap,
    Color? accent,
  }) {
    final box = Container(
      width: width,
      height: height,
      alignment: align == TextAlign.right
          ? Alignment.centerRight
          : Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: BauhausSpacing.sm),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(
            color: freezeEdge
                ? BauhausColors.ink.withValues(alpha: 0.2)
                : line,
            width: freezeEdge ? 1 : 1,
          ),
          bottom: BorderSide(color: line),
        ),
      ),
      child: accent == null
          ? child
          : Row(
              children: [
                ColoredBox(
                  color: accent,
                  child: const SizedBox(width: 4, height: double.infinity),
                ),
                const SizedBox(width: BauhausSpacing.xs),
                Expanded(child: child),
              ],
            ),
    );
    return Material(
      color: color,
      child: onTap == null ? box : InkWell(onTap: onTap, child: box),
    );
  }
}

class SheetText extends StatelessWidget {
  const SheetText(
    this.text, {
    super.key,
    this.color,
    this.align = TextAlign.left,
    this.maxLines = 2,
    this.emphasis = false,
    this.muted = false,
    this.tabular = false,
  });

  final String text;
  final Color? color;
  final TextAlign align;
  final int maxLines;
  final bool emphasis;
  final bool muted;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    var style = Theme.of(context).textTheme.bodyMedium!.copyWith(
          color: color ??
              (muted ? BauhausColors.muted : BauhausColors.ink),
          height: 1.2,
          fontWeight: emphasis ? FontWeight.w600 : FontWeight.w400,
        );
    if (tabular) {
      style = style.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );
    }
    return Text(
      text,
      textAlign: align,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}
