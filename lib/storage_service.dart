import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'design.dart';

class StoredState {
  const StoredState({required this.saved, required this.draft});

  final List<Design> saved;
  final Design? draft;
}

/// Dịch vụ lưu trữ cục bộ của Thành viên 3.
/// - Trên Android / iOS: dùng SQLite (sqflite) với 3 bảng `catalog`, `saved_designs`, `draft_design`.
/// - Trên Web / môi trường test không có SQLite native: tự động dùng `SharedPreferences` để đảm bảo chạy ổn định.
class StorageService {
  static const _prefsKey = 'backpack.designs.v1';
  static const _dbName = 'custom_backpack_designer.db';

  Database? _db;
  SharedPreferences? _prefs;
  bool _useSqlite = false;

  bool get isUsingSqlite => _useSqlite;

  bool get _supportsNativeSqlite =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> init() async {
    if (_supportsNativeSqlite) {
      try {
        final dbPath = p.join(await getDatabasesPath(), _dbName);
        _db = await openDatabase(
          dbPath,
          version: 1,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE catalog (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                liters INTEGER NOT NULL,
                base_price INTEGER NOT NULL,
                payload_json TEXT NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE saved_designs (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                model TEXT NOT NULL,
                color TEXT NOT NULL,
                pocket TEXT NOT NULL,
                charm INTEGER NOT NULL,
                updated_at INTEGER NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE draft_design (
                id INTEGER PRIMARY KEY CHECK (id = 1),
                name TEXT NOT NULL,
                model TEXT NOT NULL,
                color TEXT NOT NULL,
                pocket TEXT NOT NULL,
                charm INTEGER NOT NULL,
                updated_at INTEGER NOT NULL
              )
            ''');
          },
        );
        _useSqlite = true;
        await _syncCatalogSqlite();
        return;
      } catch (_) {
        _useSqlite = false;
      }
    }

    _prefs = await SharedPreferences.getInstance();
  }

  Future<void> _syncCatalogSqlite() async {
    final db = _db;
    if (db == null) return;
    final batch = db.batch();
    for (final product in catalogProducts) {
      batch.insert('catalog', {
        'id': product.id,
        'name': product.name,
        'liters': product.liters,
        'base_price': product.basePrice,
        'payload_json': jsonEncode(product.toJson()),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<StoredState> load() async {
    if (_useSqlite && _db != null) {
      final savedRows = await _db!.query(
        'saved_designs',
        orderBy: 'updated_at DESC',
      );
      final draftRows = await _db!.query(
        'draft_design',
        where: 'id = ?',
        whereArgs: [1],
        limit: 1,
      );

      final saved = savedRows
          .map(
            (row) => Design(
              row['model'] as String,
              id: row['id'] as String,
              name: row['name'] as String,
              color: row['color'] as String,
              pocket: row['pocket'] as String,
              charm: (row['charm'] as int) == 1,
            ),
          )
          .toList();

      Design? draft;
      if (draftRows.isNotEmpty) {
        final row = draftRows.first;
        draft = Design(
          row['model'] as String,
          id: '',
          name: row['name'] as String,
          color: row['color'] as String,
          pocket: row['pocket'] as String,
          charm: (row['charm'] as int) == 1,
        );
      }

      return StoredState(saved: saved, draft: draft);
    }

    final raw = _prefs?.getString(_prefsKey);
    if (raw == null) {
      return const StoredState(saved: [], draft: null);
    }
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final saved = <Design>[
      for (final item in (data['saved'] as List<dynamic>? ?? const []))
        Design.fromJson(item as Map<String, dynamic>),
    ];
    final draftJson = data['draft'] as Map<String, dynamic>?;
    final draft = draftJson == null ? null : Design.fromJson(draftJson);
    return StoredState(saved: saved, draft: draft);
  }

  Future<bool> saveAll({required List<Design> saved, Design? draft}) async {
    if (_useSqlite && _db != null) {
      final now = DateTime.now().millisecondsSinceEpoch;
      await _db!.transaction((txn) async {
        await txn.delete('saved_designs');
        for (var i = 0; i < saved.length; i++) {
          final d = saved[i];
          await txn.insert('saved_designs', {
            'id': d.id,
            'name': d.name,
            'model': d.model,
            'color': d.color,
            'pocket': d.pocket,
            'charm': d.charm ? 1 : 0,
            'updated_at': now - i,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }

        await txn.delete('draft_design');
        if (draft != null) {
          await txn.insert('draft_design', {
            'id': 1,
            'name': draft.name,
            'model': draft.model,
            'color': draft.color,
            'pocket': draft.pocket,
            'charm': draft.charm ? 1 : 0,
            'updated_at': now,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });
      return true;
    }

    final snapshot = jsonEncode({
      'catalog': catalogProducts.map((c) => c.toJson()).toList(),
      'saved': saved.map((d) => d.toJson()).toList(),
      'draft': draft?.toJson(),
    });
    return await _prefs?.setString(_prefsKey, snapshot) ?? false;
  }
}

