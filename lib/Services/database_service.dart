import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:payment_tracker_app/Models/payment.dart';

class DatabaseService {
  static const String tableName = 'payments';

  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'payment_tracker.db');
    return await openDatabase(
      path,
      version: 2,
      onConfigure: (db) async {
        try {
          await db.execute('PRAGMA journal_mode = WAL');
          await db.execute('PRAGMA synchronous = NORMAL');
          await db.execute('PRAGMA temp_store = MEMORY');
        } catch (_) {}
      },
      onCreate: (db, version) async {
        await _onCreate(db, version);
        await _createIndices(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createIndices(db);
        }
      },
      onOpen: (db) async {
        await _createIndices(db);
      },
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL NOT NULL,
        source TEXT NOT NULL,
        payer TEXT NOT NULL,
        dateTime TEXT NOT NULL,
        invoiceId TEXT
      )
    ''');
  }

  Future<void> _createIndices(Database db) async {
    try {
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_payments_dateTime ON payments(dateTime DESC);');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_payments_source ON payments(source);');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_payments_payer ON payments(payer);');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_payments_amount_source ON payments(amount, source);');
    } catch (_) {}
  }

  Future<int> insertPayment(Payment payment) async {
    Database db = await database;
    return await db.insert(tableName, payment.toMap());
  }

  Future<int> updatePayment(Payment payment) async {
    Database db = await database;
    return await db.update(
      tableName,
      payment.toMap(),
      where: 'id = ?',
      whereArgs: [payment.id],
    );
  }

  Future<bool> paymentExists(double amount, String source, String dateTime) async {
    Database db = await database;
    // Check if same amount and source within the same minute to prevent duplicate SMS parsing
    final datePrefix = dateTime.length >= 16 ? dateTime.substring(0, 16) : dateTime;
    var result = await db.rawQuery(
      '''
      SELECT id FROM $tableName 
      WHERE amount = ? AND LOWER(source) = LOWER(?) AND substr(dateTime, 1, 16) = ?
      LIMIT 1
      ''',
      [amount, source, datePrefix],
    );
    return result.isNotEmpty;
  }

  Future<List<Payment>> getAllPayments() async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(tableName, orderBy: 'dateTime DESC, id DESC');
    return maps.map((map) => Payment.fromMap(map)).toList();
  }

  /// Paginated query with search and filters
  Future<List<Payment>> getPaymentsPaginated({
    required int page,
    required int pageSize,
    String? searchQuery,
    String? sourceFilter,
    String? dateFilter,
  }) async {
    Database db = await database;
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      whereClauses.add('(payer LIKE ? OR source LIKE ? OR invoiceId LIKE ?)');
      final term = '%${searchQuery.trim()}%';
      whereArgs.addAll([term, term, term]);
    }

    if (sourceFilter != null && sourceFilter.isNotEmpty && sourceFilter != 'All') {
      whereClauses.add('LOWER(source) = LOWER(?)');
      whereArgs.add(sourceFilter);
    }

    if (dateFilter != null && dateFilter.isNotEmpty) {
      whereClauses.add('date(dateTime) = date(?)');
      whereArgs.add(dateFilter);
    }

    String? whereString = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;
    int offset = (page - 1) * pageSize;
    if (offset < 0) offset = 0;

    List<Map<String, dynamic>> maps = await db.query(
      tableName,
      where: whereString,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'dateTime DESC, id DESC',
      limit: pageSize,
      offset: offset,
    );
    return maps.map((map) => Payment.fromMap(map)).toList();
  }

  /// Get total count of payments matching filters
  Future<int> getPaymentsCount({
    String? searchQuery,
    String? sourceFilter,
    String? dateFilter,
  }) async {
    Database db = await database;
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      whereClauses.add('(payer LIKE ? OR source LIKE ? OR invoiceId LIKE ?)');
      final term = '%${searchQuery.trim()}%';
      whereArgs.addAll([term, term, term]);
    }

    if (sourceFilter != null && sourceFilter.isNotEmpty && sourceFilter != 'All') {
      whereClauses.add('LOWER(source) = LOWER(?)');
      whereArgs.add(sourceFilter);
    }

    if (dateFilter != null && dateFilter.isNotEmpty) {
      whereClauses.add('date(dateTime) = date(?)');
      whereArgs.add(dateFilter);
    }

    String? whereString = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;

    var result = await db.rawQuery(
      '''
      SELECT COUNT(*) as count FROM $tableName
      ${whereString != null ? 'WHERE $whereString' : ''}
      ''',
      whereArgs.isNotEmpty ? whereArgs : null,
    );

    if (result.isNotEmpty && result.first['count'] != null) {
      return (result.first['count'] as num).toInt();
    }
    return 0;
  }

  Future<List<Payment>> getPaymentsByDate(String date) async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT * FROM payments WHERE dateTime LIKE ? ORDER BY dateTime DESC, id DESC
    ''', ['$date%']);
    return maps.map((map) => Payment.fromMap(map)).toList();
  }

  Future<double> getDailyTotal(String date) async {
    Database db = await database;
    var result = await db.rawQuery('''
      SELECT SUM(amount) as total FROM payments WHERE dateTime LIKE ?
    ''', ['$date%']);
    if (result.isNotEmpty && result.first['total'] != null) {
      return (result.first['total'] as num).toDouble();
    }
    return 0.0;
  }

  Future<double> getTotalAmount() async {
    Database db = await database;
    var result = await db.rawQuery('SELECT SUM(amount) as total FROM payments');
    if (result.isNotEmpty && result.first['total'] != null) {
      return (result.first['total'] as num).toDouble();
    }
    return 0.0;
  }

  Future<int> removeDemoPayments() async {
    Database db = await database;
    return await db.delete(
      tableName,
      where: 'invoiceId IN (?, ?, ?, ?, ?) OR payer IN (?, ?, ?, ?, ?)',
      whereArgs: [
        'UPI-90412',
        'UPI-88421',
        'PAYTM-1049',
        'NEFT-5512',
        'CASH-002',
        'Aarav Sharma',
        'Sneha Patel',
        'Vikram Singh',
        'Rajesh Enterprises',
        'Ananya Roy',
      ],
    );
  }

  Future<int> deletePayment(int id) async {
    Database db = await database;
    return await db.delete(
      tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> clearAllPayments() async {
    Database db = await database;
    return await db.delete(tableName);
  }
}
