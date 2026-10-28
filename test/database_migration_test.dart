import 'package:bau_emb/data/database/database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('schema 2 får updated_at utan strftime-default', () async {
    final raw = sqlite3.openInMemory();
    raw
      ..execute('''
        CREATE TABLE articles (
          id TEXT NOT NULL PRIMARY KEY,
          supplier TEXT NOT NULL,
          sku TEXT NOT NULL,
          name TEXT NOT NULL,
          product_url TEXT NULL,
          unit TEXT NOT NULL,
          pieces_per_pallet INTEGER NULL,
          target_quantity REAL NOT NULL,
          sort_order INTEGER NOT NULL DEFAULT 0,
          notes TEXT NULL,
          manual_order INTEGER NOT NULL DEFAULT 0
            CHECK ("manual_order" IN (0, 1))
        )
      ''')
      ..execute('''
        CREATE TABLE inventory_sessions (
          id TEXT NOT NULL PRIMARY KEY,
          started_at INTEGER NOT NULL,
          completed_at INTEGER NULL,
          note TEXT NULL
        )
      ''')
      ..execute('''
        CREATE TABLE inventory_lines (
          session_id TEXT NOT NULL,
          article_id TEXT NOT NULL,
          counted_quantity REAL NOT NULL,
          PRIMARY KEY (session_id, article_id)
        )
      ''')
      ..execute('PRAGMA user_version = 2')
      ..execute(
        "INSERT INTO articles (id, supplier, sku, name, unit, target_quantity) "
        "VALUES ('a', 'rajapack', '1', 'Kartong', 'piece', 2)",
      );

    final db = AppDatabase.forTesting(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final article = await (db.select(db.articles)..where((a) => a.id.equals('a')))
        .getSingle();
    expect(article.name, 'Kartong');
    expect(article.updatedAt.isAfter(DateTime(2020)), isTrue);
    expect(await db.meta('missing'), isNull);
  });

  test('schema 3 får prisfält vid uppgradering till 4', () async {
    final raw = sqlite3.openInMemory();
    raw
      ..execute('''
        CREATE TABLE articles (
          id TEXT NOT NULL PRIMARY KEY,
          supplier TEXT NOT NULL,
          sku TEXT NOT NULL,
          name TEXT NOT NULL,
          product_url TEXT NULL,
          unit TEXT NOT NULL,
          pieces_per_pallet INTEGER NULL,
          target_quantity REAL NOT NULL,
          sort_order INTEGER NOT NULL DEFAULT 0,
          notes TEXT NULL,
          manual_order INTEGER NOT NULL DEFAULT 0
            CHECK ("manual_order" IN (0, 1)),
          updated_at INTEGER NOT NULL DEFAULT 0
        )
      ''')
      ..execute('''
        CREATE TABLE inventory_sessions (
          id TEXT NOT NULL PRIMARY KEY,
          started_at INTEGER NOT NULL,
          completed_at INTEGER NULL,
          note TEXT NULL,
          updated_at INTEGER NOT NULL DEFAULT 0
        )
      ''')
      ..execute('''
        CREATE TABLE inventory_lines (
          session_id TEXT NOT NULL,
          article_id TEXT NOT NULL,
          counted_quantity REAL NOT NULL,
          updated_at INTEGER NOT NULL DEFAULT 0,
          PRIMARY KEY (session_id, article_id)
        )
      ''')
      ..execute('''
        CREATE TABLE sync_meta (
          key TEXT NOT NULL PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''')
      ..execute('PRAGMA user_version = 3')
      ..execute(
        "INSERT INTO articles (id, supplier, sku, name, unit, target_quantity) "
        "VALUES ('a', 'rajapack', '1', 'Kartong', 'piece', 2)",
      );

    final db = AppDatabase.forTesting(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final article = await (db.select(db.articles)..where((a) => a.id.equals('a')))
        .getSingle();
    expect(article.unitPriceExVat, isNull);
    expect(article.priceUnitLabel, isNull);
  });
}
