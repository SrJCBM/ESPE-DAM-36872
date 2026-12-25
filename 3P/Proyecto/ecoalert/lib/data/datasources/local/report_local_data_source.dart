import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../domain/entities/report.dart';
import '../../models/report_model.dart';

/// Copia local de los reportes y cola de envíos pendientes en SQLite.
class ReportLocalDataSource {
  ReportLocalDataSource(this._database);

  static Future<ReportLocalDataSource> open(
    String path, {
    DatabaseFactory? factory,
  }) async {
    final database = await (factory ?? databaseFactory).openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE cached_reports ('
            'id TEXT PRIMARY KEY, created_at TEXT NOT NULL, '
            'data TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE pending_reports ('
            'id TEXT PRIMARY KEY, user_id TEXT NOT NULL, '
            'created_at TEXT NOT NULL, data TEXT NOT NULL)',
          );
        },
      ),
    );
    return ReportLocalDataSource(database);
  }

  final Database _database;

  Future<List<Report>> cached() => _read('cached_reports');

  Future<void> replaceCache(List<Report> reports) =>
      _database.transaction((txn) async {
        await txn.delete('cached_reports');
        final batch = txn.batch();
        for (final report in reports) {
          batch.insert('cached_reports', {
            'id': report.id,
            'created_at': report.createdAt.toIso8601String(),
            'data': jsonEncode(ReportModel.toJson(report)),
          });
        }
        await batch.commit(noResult: true);
      });

  Future<List<Report>> pending({String? userId}) =>
      _read('pending_reports', userId: userId);

  Future<void> enqueue(Report report) => _database.insert('pending_reports', {
    'id': report.id,
    'user_id': report.userId,
    'created_at': report.createdAt.toIso8601String(),
    'data': jsonEncode(ReportModel.toJson(report)),
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  /// Marca un envío rechazado, si todavía está en la cola.
  Future<void> markRejected(Report report) => _database.update(
    'pending_reports',
    {'data': jsonEncode(ReportModel.toJson(report.copyWith(isRejected: true)))},
    where: 'id = ?',
    whereArgs: [report.id],
  );

  Future<void> dequeue(String id) =>
      _database.delete('pending_reports', where: 'id = ?', whereArgs: [id]);

  Future<void> clearCache() => _database.delete('cached_reports');

  Future<void> close() => _database.close();

  Future<List<Report>> _read(String table, {String? userId}) async {
    final rows = await _database.query(
      table,
      where: userId == null ? null : 'user_id = ?',
      whereArgs: userId == null ? null : [userId],
      orderBy: 'created_at DESC',
    );
    return [
      for (final row in rows)
        ReportModel.fromJson(
          jsonDecode(row['data']! as String) as Map<String, dynamic>,
        ),
    ];
  }
}
