import 'dart:async';
import 'dart:convert';

import '../storage/preferences_service.dart';
import '../storage/storage_keys.dart';

/// Tiny JSON document store acting as the mock backend's database.
///
/// Rows are stored as JSON maps, exactly as a REST API would return them, and
/// mock data sources turn them into typed models with `Model.fromJson`. That
/// keeps the JSON serialization path exercised in mock mode.
///
/// When a [PreferencesService] is supplied, tables persist across app
/// restarts so bookings, wallet top-ups and profile edits survive.
class MockDatabase {
  MockDatabase({this._persistence});

  final PreferencesService? _persistence;
  final Map<String, Map<String, Map<String, dynamic>>> _tables = {};
  int _idCounter = 0;

  /// Returns a deep copy of the row, or null.
  Map<String, dynamic>? find(String table, String id) {
    final row = _table(table)[id];
    return row == null ? null : _copy(row);
  }

  /// Returns deep copies of all rows in insertion order.
  List<Map<String, dynamic>> all(String table) =>
      _table(table).values.map(_copy).toList();

  List<Map<String, dynamic>> where(
    String table,
    bool Function(Map<String, dynamic> row) test,
  ) => all(table).where(test).toList();

  void upsert(String table, String id, Map<String, dynamic> row) {
    _table(table)[id] = _copy(row);
    _persist(table);
  }

  bool delete(String table, String id) {
    final removed = _table(table).remove(id) != null;
    if (removed) _persist(table);
    return removed;
  }

  bool isEmpty(String table) => _table(table).isEmpty;

  /// Inserts [rows] only when the table has never been populated.
  void seedIfEmpty(String table, Map<String, Map<String, dynamic>> rows) {
    if (!isEmpty(table)) return;
    _table(
      table,
    ).addAll({for (final entry in rows.entries) entry.key: _copy(entry.value)});
    _persist(table);
  }

  void clearTable(String table) {
    _table(table).clear();
    _persist(table);
  }

  /// Unique, sortable id such as `ride_1733389200000_3`.
  String nextId(String prefix) =>
      '${prefix}_${DateTime.now().millisecondsSinceEpoch}_${_idCounter++}';

  Map<String, Map<String, dynamic>> _table(String name) {
    return _tables.putIfAbsent(name, () => _load(name));
  }

  Map<String, Map<String, dynamic>> _load(String table) {
    final raw = _persistence?.getString(_key(table));
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (id, row) => MapEntry(id, Map<String, dynamic>.from(row as Map)),
      );
    } on Object {
      // Corrupt cache: start the table fresh rather than crash.
      return {};
    }
  }

  void _persist(String table) {
    final persistence = _persistence;
    if (persistence == null) return;
    unawaited(persistence.setString(_key(table), jsonEncode(_tables[table])));
  }

  String _key(String table) => '${StorageKeys.mockDatabasePrefix}$table';

  static Map<String, dynamic> _copy(Map<String, dynamic> row) =>
      jsonDecode(jsonEncode(row)) as Map<String, dynamic>;
}
