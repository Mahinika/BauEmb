import 'package:bau_emb/features/sheet/sheet_table.dart';
import 'package:bau_emb/strings_sv.dart';
import 'package:bau_emb/theme/bauhaus_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('SheetTable visar rubriker och rader', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: bauhausTheme(),
        home: Scaffold(
          body: SheetTable(
            rowCount: 2,
            frozenLabel: StringsSv.name,
            frozenWidth: 120,
            columns: const [
              SheetColumn(label: StringsSv.sku, width: 80),
              SheetColumn(label: StringsSv.target, width: 80),
            ],
            frozenCell: (context, row) => SheetText('Artikel $row'),
            cellBuilder: (context, row, column) =>
                SheetText(column == 0 ? 'SKU$row' : '10 st'),
          ),
        ),
      ),
    );

    expect(find.text(StringsSv.name.toUpperCase()), findsOneWidget);
    expect(find.text(StringsSv.sku.toUpperCase()), findsOneWidget);
    expect(find.text(StringsSv.target.toUpperCase()), findsOneWidget);
    expect(find.text('Artikel 0'), findsOneWidget);
    expect(find.text('SKU1'), findsOneWidget);
  });
}
