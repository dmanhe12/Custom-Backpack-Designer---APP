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
          version: 2,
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
                extra_json TEXT NOT NULL DEFAULT '{}',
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
                extra_json TEXT NOT NULL DEFAULT '{}',
                updated_at INTEGER NOT NULL
              )
            ''');
          },
          onUpgrade: (db, oldVersion, newVersion) async {
            if (oldVersion < 2) {
              await db.execute(
                "ALTER TABLE saved_designs ADD COLUMN extra_json TEXT NOT NULL DEFAULT '{}'",
              );
              await db.execute(
                "ALTER TABLE draft_design ADD COLUMN extra_json TEXT NOT NULL DEFAULT '{}'",
              );
            }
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
    batch.delete(
      'catalog',
      where: 'id IN (?, ?)',
      whereArgs: ['Mint Green', 'Pale Trail'],
    );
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

  Design _designFromRow(Map<String, Object?> row, {bool isDraft = false}) {
    final extraRaw = (row['extra_json'] as String?) ?? '{}';
    final extra = jsonDecode(extraRaw) as Map<String, dynamic>;
    return Design(
      row['model'] as String,
      id: isDraft ? '' : (row['id'] as String),
      name: row['name'] as String,
      color: row['color'] as String,
      pocket: row['pocket'] as String,
      charm: (row['charm'] as int) == 1,
      size: (extra['size'] as String?) ?? 'M',
      sizeScale: (extra['sizeScale'] as num?)?.toDouble(),
      lining: extra['lining'] ?? 'Kem',
      sleeve: extra['sleeve'] ?? false,
      innerZip: extra['innerZip'] ?? false,
      casePosition: extra['casePosition'] as String? ?? 'Không gắn',
      frontPosition: extra['frontPosition'] as String? ?? 'Giữa',
      frontPocket: extra['frontPocket'] as bool? ?? false,
      frontPocketScale: (extra['frontPocketScale'] as num?)?.toDouble() ?? 1.0,
      leftTint: extra['leftTint'] as String?,
      rightTint: extra['rightTint'] as String?,
      leftPocketScale: (extra['leftPocketScale'] as num?)?.toDouble(),
      rightPocketScale: (extra['rightPocketScale'] as num?)?.toDouble(),
      sidePocketScale: (extra['sidePocketScale'] as num?)?.toDouble() ?? 1.0,
      strapWidthScale: (extra['strapWidthScale'] as num?)?.toDouble() ?? 1.0,
      accentColor: (extra['accentColor'] as String?) ?? 'Đồng bộ',
      strapColor: (extra['strapColor'] as String?) ?? 'Đồng bộ',
      zipper: (extra['zipper'] as String?) ?? defaultZipper,
      zipperLayout: (extra['zipperLayout'] as String?) ?? 'Cơ bản',
      material: (extra['material'] as String?) ?? 'Canvas',
      leftPocket: (extra['leftPocket'] as String?) ?? 'Không gắn',
      pocketPos: (extra['pocketPos'] as String?) ?? 'Dưới',
      leftPocketPos: (extra['leftPocketPos'] as String?) ?? 'Dưới',
      swapSides: (extra['swapSides'] as bool?) ?? false,
      interior: readInterior(extra["interior"]),
      charmId: readCharmId(extra['charmId']),
      charmPos: (extra['charmPos'] as String?) ?? 'Trái',
      waterBottle: (extra['waterBottle'] as bool?) ?? false,
      rainCover: (extra['rainCover'] as bool?) ?? false,
      reflective: (extra['reflective'] as bool?) ?? false,
      chestStrap: (extra['chestStrap'] as bool?) ?? false,
      backZip: (extra['backZip'] as bool?) ?? false,
      sticker: stickerByName(extra['sticker'] as String? ?? '').name,
      monogram: (extra['monogram'] as String?) ?? '',
      monogramColor: (extra['monogramColor'] as String?) ?? 'Nâu đậm',
    );
  }

  String _extraJson(Design d) => jsonEncode({
    'size': d.size,
    'sizeScale': d.sizeScale,
    'lining': d.lining,
    'sleeve': d.sleeve,
    'innerZip': d.innerZip,
    'casePosition': d.casePosition,
    'frontPosition': d.frontPosition,
    'frontPocket': d.frontPocket,
    'frontPocketScale': d.frontPocketScale,
    'leftTint': d.leftTint,
    'rightTint': d.rightTint,
    'leftPocketScale': d.leftPocketScale,
    'rightPocketScale': d.rightPocketScale,
    'sidePocketScale': d.sidePocketScale,
    'strapWidthScale': d.strapWidthScale,
    'accentColor': d.accentColor,
    'strapColor': d.strapColor,
    'zipper': d.zipper,
    'zipperLayout': d.zipperLayout,
    'material': d.material,
    'leftPocket': d.leftPocket,
    'pocketPos': d.pocketPos,
    'leftPocketPos': d.leftPocketPos,
    'swapSides': d.swapSides,
    'interior': encodeInterior(d.interior),
    'charmId': d.charmId,
    'charmPos': d.charmPos,
    'waterBottle': d.waterBottle,
    'rainCover': d.rainCover,
    'reflective': d.reflective,
    'chestStrap': d.chestStrap,
    'backZip': d.backZip,
    'sticker': d.sticker,
    'monogram': d.monogram,
    'monogramColor': d.monogramColor,
  });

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

      final saved = savedRows.map((row) => _designFromRow(row)).toList();
      final draft = draftRows.isEmpty
          ? null
          : _designFromRow(draftRows.first, isDraft: true);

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
            'extra_json': _extraJson(d),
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
            'extra_json': _extraJson(draft),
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
