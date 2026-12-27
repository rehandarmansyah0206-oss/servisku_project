import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'utils.dart';

class Session {
  static Future<void> save(int id, String name) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('uid', id);
    await p.setString('uname', name);
  }

  static Future<bool> isLoggedIn() async => (await SharedPreferences.getInstance()).containsKey('uid');

  static Future<String> name() async => (await SharedPreferences.getInstance()).getString('uname') ?? 'Admin';

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('uid');
    await p.remove('uname');
  }
}

class DB {
  DB._();
  static final DB I = DB._();

  /// Naik setiap ada perubahan data, supaya semua halaman memuat ulang.
  final ValueNotifier<int> version = ValueNotifier(0);
  Database? _db;

  Future<Database> get db async => _db ??= await _open();
  void _bump() => version.value++;

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'serviku.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (d) async => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: (d, v) async {
        await d.execute('''CREATE TABLE users(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          email TEXT NOT NULL UNIQUE,
          password TEXT NOT NULL)''');
        await d.execute('''CREATE TABLE customers(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          phone TEXT NOT NULL,
          address TEXT)''');
        await d.execute('''CREATE TABLE vehicles(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          customer_id INTEGER NOT NULL,
          plate TEXT NOT NULL,
          brand TEXT NOT NULL,
          model TEXT NOT NULL,
          year TEXT,
          color TEXT,
          FOREIGN KEY(customer_id) REFERENCES customers(id) ON DELETE CASCADE)''');
        await d.execute('''CREATE TABLE services(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          invoice TEXT NOT NULL UNIQUE,
          customer_id INTEGER NOT NULL,
          vehicle_id INTEGER NOT NULL,
          date TEXT NOT NULL,
          complaint TEXT,
          damage TEXT,
          status TEXT NOT NULL,
          FOREIGN KEY(customer_id) REFERENCES customers(id) ON DELETE CASCADE,
          FOREIGN KEY(vehicle_id) REFERENCES vehicles(id) ON DELETE CASCADE)''');
        await d.execute('''CREATE TABLE service_items(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          service_id INTEGER NOT NULL,
          name TEXT NOT NULL,
          type TEXT NOT NULL,
          qty INTEGER NOT NULL,
          price INTEGER NOT NULL,
          FOREIGN KEY(service_id) REFERENCES services(id) ON DELETE CASCADE)''');
      },
    );
  }

  List<Rec> _m(List<Map<String, Object?>> r) => r.map((e) => Map<String, dynamic>.from(e)).toList();

  // ---------------- Auth ----------------
  String _hash(String p) => sha256.convert(utf8.encode('serviku::$p')).toString();

  Future<String?> register(String name, String email, String pass) async {
    final d = await db;
    final em = email.toLowerCase();
    final ex = await d.query('users', where: 'email = ?', whereArgs: [em]);
    if (ex.isNotEmpty) return 'Email sudah terdaftar';
    final id = await d.insert('users', {'name': name, 'email': em, 'password': _hash(pass)});
    await Session.save(id, name);
    return null;
  }

  Future<bool> login(String email, String pass) async {
    final d = await db;
    final r = await d.query('users',
        where: 'email = ? AND password = ?', whereArgs: [email.toLowerCase(), _hash(pass)]);
    if (r.isEmpty) return false;
    await Session.save(r.first['id'] as int, r.first['name'] as String);
    return true;
  }

  // ---------------- CRUD umum ----------------
  Future<int> insert(String table, Rec v) async {
    final id = await (await db).insert(table, v);
    _bump();
    return id;
  }

  Future<void> update(String table, int id, Rec v) async {
    await (await db).update(table, v, where: 'id = ?', whereArgs: [id]);
    _bump();
  }

  Future<void> delete(String table, int id) async {
    await (await db).delete(table, where: 'id = ?', whereArgs: [id]);
    _bump();
  }

  Future<Rec?> get(String table, int id) async {
    final r = await (await db).query(table, where: 'id = ?', whereArgs: [id], limit: 1);
    return r.isEmpty ? null : Map<String, dynamic>.from(r.first);
  }

  // ---------------- Pelanggan & kendaraan ----------------
  Future<List<Rec>> customers([String q = '']) async {
    final like = '%$q%';
    final r = await (await db).rawQuery('''
      SELECT c.*, (SELECT COUNT(*) FROM vehicles v WHERE v.customer_id = c.id) AS vcount
      FROM customers c
      WHERE c.name LIKE ? OR c.phone LIKE ? OR c.address LIKE ?
      ORDER BY c.name COLLATE NOCASE''', [like, like, like]);
    return _m(r);
  }

  Future<List<Rec>> vehicles({String q = '', int? customerId}) async {
    final like = '%$q%';
    final args = <Object?>[like, like, like, like];
    var where = '(v.plate LIKE ? OR v.brand LIKE ? OR v.model LIKE ? OR c.name LIKE ?)';
    if (customerId != null) {
      where += ' AND v.customer_id = ?';
      args.add(customerId);
    }
    final r = await (await db).rawQuery('''
      SELECT v.*, c.name AS cname FROM vehicles v
      JOIN customers c ON c.id = v.customer_id
      WHERE $where ORDER BY v.plate COLLATE NOCASE''', args);
    return _m(r);
  }

  // ---------------- Servis ----------------
  static const _svcSelect = '''
    SELECT s.*, c.name AS cname, c.phone AS cphone, c.address AS caddress,
           v.plate, v.brand, v.model, v.year AS vyear, v.color AS vcolor,
           (SELECT IFNULL(SUM(i.qty * i.price), 0) FROM service_items i WHERE i.service_id = s.id) AS total
    FROM services s
    JOIN customers c ON c.id = s.customer_id
    JOIN vehicles v ON v.id = s.vehicle_id''';

  Future<List<Rec>> services({
    String q = '',
    List<String>? statuses,
    int? customerId,
    int? vehicleId,
    String? month,
    int? limit,
  }) async {
    final where = <String>[];
    final args = <Object?>[];
    if (q.trim().isNotEmpty) {
      where.add('(s.invoice LIKE ? OR c.name LIKE ? OR v.plate LIKE ? OR v.brand LIKE ? OR v.model LIKE ? OR s.complaint LIKE ?)');
      args.addAll(List.filled(6, '%${q.trim()}%'));
    }
    if (statuses != null && statuses.isNotEmpty) {
      final marks = List.filled(statuses.length, '?').join(',');
      where.add('s.status IN ($marks)');
      args.addAll(statuses);
    }
    if (customerId != null) {
      where.add('s.customer_id = ?');
      args.add(customerId);
    }
    if (vehicleId != null) {
      where.add('s.vehicle_id = ?');
      args.add(vehicleId);
    }
    if (month != null) {
      where.add('s.date LIKE ?');
      args.add('$month%');
    }
    final w = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final lim = limit == null ? '' : 'LIMIT $limit';
    final r = await (await db).rawQuery('$_svcSelect $w ORDER BY s.date DESC, s.id DESC $lim', args);
    return _m(r);
  }

  Future<Rec?> service(int id) async {
    final r = await (await db).rawQuery('$_svcSelect WHERE s.id = ?', [id]);
    return r.isEmpty ? null : Map<String, dynamic>.from(r.first);
  }

  Future<List<Rec>> items(int serviceId) async {
    final r = await (await db).query('service_items', where: 'service_id = ?', whereArgs: [serviceId], orderBy: 'id');
    return _m(r);
  }

  Future<String> _nextInvoice(DatabaseExecutor t, String date) async {
    final prefix = 'SRV-${date.replaceAll('-', '')}-';
    var n = (Sqflite.firstIntValue(await t.rawQuery('SELECT COUNT(*) FROM services WHERE invoice LIKE ?', ['$prefix%'])) ?? 0) + 1;
    while (true) {
      final inv = '$prefix${n.toString().padLeft(3, '0')}';
      final ex = await t.query('services', where: 'invoice = ?', whereArgs: [inv], limit: 1);
      if (ex.isEmpty) return inv;
      n++;
    }
  }

  Future<int> saveService(Rec s, List<Rec> items, {int? id}) async {
    final d = await db;
    var sid = id ?? 0;
    await d.transaction((t) async {
      if (id == null) {
        s['invoice'] = await _nextInvoice(t, s['date'] as String);
        sid = await t.insert('services', s);
      } else {
        await t.update('services', s, where: 'id = ?', whereArgs: [id]);
        await t.delete('service_items', where: 'service_id = ?', whereArgs: [id]);
      }
      for (final it in items) {
        await t.insert('service_items', {
          'service_id': sid,
          'name': it['name'],
          'type': it['type'],
          'qty': it['qty'],
          'price': it['price'],
        });
      }
    });
    _bump();
    return sid;
  }

  Future<void> setStatus(int id, String status) => update('services', id, {'status': status});

  // ---------------- Dashboard & laporan ----------------
  Future<int> _income(String ym) async {
    final r = await (await db).rawQuery(
      "SELECT IFNULL(SUM(i.qty * i.price), 0) FROM service_items i "
      "JOIN services s ON s.id = i.service_id "
      "WHERE s.date LIKE ? AND s.status IN ('Selesai','Diambil')",
      ['$ym%'],
    );
    return Sqflite.firstIntValue(r) ?? 0;
  }

  Future<Rec> stats() async {
    final d = await db;
    Future<int> n(String sql, [List<Object?> a = const []]) async => Sqflite.firstIntValue(await d.rawQuery(sql, a)) ?? 0;
    final ym = DateFormat('yyyy-MM').format(DateTime.now());
    final by = <String, int>{};
    for (final s in kStatuses) {
      by[s] = await n('SELECT COUNT(*) FROM services WHERE status = ?', [s]);
    }
    return {
      'customers': await n('SELECT COUNT(*) FROM customers'),
      'vehicles': await n('SELECT COUNT(*) FROM vehicles'),
      'total': await n('SELECT COUNT(*) FROM services'),
      'monthCount': await n('SELECT COUNT(*) FROM services WHERE date LIKE ?', ['$ym%']),
      'income': await _income(ym),
      'byStatus': by,
    };
  }

  Future<List<Rec>> revenueSeries(int n) async {
    final now = DateTime.now();
    final out = <Rec>[];
    for (var k = n - 1; k >= 0; k--) {
      final m = DateTime(now.year, now.month - k, 1);
      out.add({
        'label': DateFormat('MMM', 'id_ID').format(m),
        'total': await _income(DateFormat('yyyy-MM').format(m)),
      });
    }
    return out;
  }

  Future<Rec> report(String ym) async {
    final list = await services(month: ym);
    final done = list.where((s) => s['status'] == 'Selesai' || s['status'] == 'Diambil');
    final revenue = done.fold<int>(0, (a, s) => a + (s['total'] as int));
    final by = {for (final s in kStatuses) s: list.where((e) => e['status'] == s).length};
    final rows = await (await db).rawQuery(
      "SELECT i.type AS type, IFNULL(SUM(i.qty * i.price), 0) AS t FROM service_items i "
      "JOIN services s ON s.id = i.service_id "
      "WHERE s.date LIKE ? AND s.status IN ('Selesai','Diambil') GROUP BY i.type",
      ['$ym%'],
    );
    var jasa = 0, part = 0;
    for (final r in rows) {
      if (r['type'] == 'Jasa') {
        jasa = r['t'] as int;
      } else {
        part = r['t'] as int;
      }
    }
    return {'services': list, 'count': list.length, 'revenue': revenue, 'jasa': jasa, 'part': part, 'byStatus': by};
  }
}
