import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// SQLite database helper using singleton pattern
/// Manages local data persistence for offline functionality
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  /// Get database instance, initialize if not exists
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('eventpass.db');
    return _database!;
  }

  /// Initialize database with versioning support
  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1, // Increment version to trigger upgrade
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  /// Handle database schema upgrades
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    /// Handle database schema upgrades
    await db.execute('DROP TABLE IF EXISTS events');
    await db.execute('DROP TABLE IF EXISTS guests');
    await db.execute('DROP TABLE IF EXISTS tickets');
    await db.execute('DROP TABLE IF EXISTS attendance_queue');
    await _createDB(db, newVersion);
  }

  /// Create all database tables with schema
  Future<void> _createDB(Database db, int version) async {
    // Events table - stores event information
    await db.execute('''
      CREATE TABLE events (
        id INTEGER PRIMARY KEY,
        userID INTEGER,
        name TEXT,
        description TEXT,
        location TEXT,
        date TEXT,
        time TEXT,
        token TEXT
      )
    ''');

    // Guests table - stores guest information with face recognition data
    await db.execute('''
      CREATE TABLE guests (
        id INTEGER PRIMARY KEY,
        userID INTEGER,
        fullName TEXT,
        affiliation TEXT,
        email TEXT,
        phone TEXT,
        faceEmbedding TEXT,
        photoUrl TEXT,
        category TEXT
      )
    ''');

    // Tickets table - links guests to events with check-in status
    await db.execute('''
      CREATE TABLE tickets (
        id INTEGER PRIMARY KEY,
        eventID INTEGER,
        guestID INTEGER,
        categoryID INTEGER,
        fullName TEXT,
        email TEXT,
        affiliation TEXT,
        category TEXT,
        status TEXT,
        qrCode TEXT,
        scannedAt TEXT
      )
    ''');

    // Attendance queue - stores offline check-ins for later sync
    await db.execute('''
      CREATE TABLE attendance_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ticketID INTEGER,
        scannedTime TEXT,
        method TEXT DEFAULT 'qr',
        isSynced INTEGER DEFAULT 0
      )
    ''');
  }

  // ============================================================================
  // Generic Helper Methods
  // ============================================================================

  /// Insert or update a record in the specified table
  Future<void> insertOrUpdate(String table, Map<String, dynamic> data) async {
    final db = await instance.database;
    await db.insert(table, data, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Query all records from a table
  Future<List<Map<String, dynamic>>> queryAll(String table) async {
    final db = await instance.database;
    return await db.query(table);
  }

  /// Delete all records from a table
  Future<void> deleteAll(String table) async {
    final db = await instance.database;
    await db.delete(table);
  }

  /// Delete a specific record by ID
  Future<int> delete(String table, int id) async {
    final db = await instance.database;
    return await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }
}

// ==============================================================================
// Debug Functions - Database Content Inspection
// ==============================================================================

/// Entry point for debugging database contents
void debugPrintTable() async {
  await printAllTables();
}

/// Print contents of all database tables for debugging
Future<void> printAllTables() async {
  final tables = ['events', 'guests', 'tickets', 'attendance_queue'];
  for (final table in tables) {
    print('===== TABLE: $table =====');
    await printAllFromTable(table);
  }
}

/// Print only tickets table contents for debugging
Future<void> printTicketsOnly() async {
  print('===== TABLE: tickets =====');
  await printAllFromTable('tickets');
}

/// Print all records from a specific table with formatted output
Future<void> printAllFromTable(String tableName) async {
  final db = await DatabaseHelper.instance.database;
  final result = await db.query(tableName);

  if (result.isEmpty) {
    print('(empty table)');
    return;
  }

  for (var row in result) {
    print('---');
    row.forEach((key, value) {
      // Highlight QR code and status for tickets table
      if (tableName == 'tickets' && (key == 'qrCode' || key == 'status')) {
        print('>>> $key: $value <<<');
      } else {
        print('$key: $value');
      }
    });
  }
}
