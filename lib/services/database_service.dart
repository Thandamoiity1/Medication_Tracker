import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/medication.dart';
import '../models/medication_history.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  // Get database instance (singleton pattern)
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('medication_tracker.db');
    return _database!;
  }

  // Initialize database
  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  // Create database tables
  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const textTypeNullable = 'TEXT';
    const intType = 'INTEGER NOT NULL';

    // Create medications table
    await db.execute('''
      CREATE TABLE medications (
        id $idType,
        name $textType,
        dosage $textType,
        frequency $textType,
        times $textType,
        notes $textTypeNullable,
        is_active $intType,
        created_at $textType,
        updated_at $textType
      )
    ''');

    // Create medication_history table
    await db.execute('''
      CREATE TABLE medication_history (
        id $idType,
        medication_id $intType,
        scheduled_time $textType,
        taken_time $textTypeNullable,
        status $textType,
        notes $textTypeNullable,
        created_at $textType,
        FOREIGN KEY (medication_id) REFERENCES medications (id) ON DELETE CASCADE
      )
    ''');
  }

  // Create a new medication
  Future<Medication> createMedication(Medication medication) async {
    final db = await instance.database;
    final id = await db.insert('medications', medication.toMap());
    return medication.copyWith(id: id);
  }

  // Read single medication by ID
  Future<Medication?> getMedication(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      'medications',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Medication.fromMap(maps.first);
    } else {
      return null;
    }
  }

  // Read all medications
  Future<List<Medication>> getAllMedications() async {
    final db = await instance.database;
    final result = await db.query('medications', orderBy: 'name ASC');
    return result.map((map) => Medication.fromMap(map)).toList();
  }

  // Read only active medications
  Future<List<Medication>> getActiveMedications() async {
    final db = await instance.database;
    final result = await db.query(
      'medications',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'name ASC',
    );
    return result.map((map) => Medication.fromMap(map)).toList();
  }

  // Update a medication
  Future<int> updateMedication(Medication medication) async {
    final db = await instance.database;
    return db.update(
      'medications',
      medication.toMap(),
      where: 'id = ?',
      whereArgs: [medication.id],
    );
  }

  // Delete a medication (soft delete - mark as inactive)
  Future<int> deactivateMedication(int id) async {
    final db = await instance.database;
    return db.update(
      'medications',
      {'is_active': 0, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Delete a medication permanently
  Future<int> deleteMedication(int id) async {
    final db = await instance.database;
    return db.delete('medications', where: 'id = ?', whereArgs: [id]);
  }

  // Create a history entry
  Future<MedicationHistory> createHistory(MedicationHistory history) async {
    final db = await instance.database;
    final id = await db.insert('medication_history', history.toMap());
    return history.copyWith(id: id);
  }

  // Get history for a specific medication
  Future<List<MedicationHistory>> getMedicationHistory(int medicationId) async {
    final db = await instance.database;
    final result = await db.query(
      'medication_history',
      where: 'medication_id = ?',
      whereArgs: [medicationId],
      orderBy: 'scheduled_time DESC',
    );
    return result.map((map) => MedicationHistory.fromMap(map)).toList();
  }

  // Get all history entries
  Future<List<MedicationHistory>> getAllHistory() async {
    final db = await instance.database;
    final result = await db.query(
      'medication_history',
      orderBy: 'scheduled_time DESC',
    );
    return result.map((map) => MedicationHistory.fromMap(map)).toList();
  }

  // Get history for a date range
  Future<List<MedicationHistory>> getHistoryByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final db = await instance.database;
    final result = await db.query(
      'medication_history',
      where: 'scheduled_time BETWEEN ? AND ?',
      whereArgs: [startDate.toIso8601String(), endDate.toIso8601String()],
      orderBy: 'scheduled_time DESC',
    );
    return result.map((map) => MedicationHistory.fromMap(map)).toList();
  }

  // Get today's medication history
  Future<List<MedicationHistory>> getTodayHistory() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);
    return getHistoryByDateRange(startOfDay, endOfDay);
  }

  // Update history entry
  Future<int> updateHistory(MedicationHistory history) async {
    final db = await instance.database;
    return db.update(
      'medication_history',
      history.toMap(),
      where: 'id = ?',
      whereArgs: [history.id],
    );
  }

  // Mark medication as taken
  Future<int> markMedicationTaken(int historyId, {String? notes}) async {
    final db = await instance.database;
    return db.update(
      'medication_history',
      {
        'status': MedicationStatus.taken,
        'taken_time': DateTime.now().toIso8601String(),
        'notes': notes,
      },
      where: 'id = ?',
      whereArgs: [historyId],
    );
  }

  // ==================== STATISTICS & ANALYTICS ====================

  // Calculate adherence rate for a medication
  Future<double> getMedicationAdherence(int medicationId, int days) async {
    final db = await instance.database;
    final startDate = DateTime.now().subtract(Duration(days: days));

    final total = await db.rawQuery(
      '''
      SELECT COUNT(*) as count 
      FROM medication_history 
      WHERE medication_id = ? 
      AND scheduled_time >= ?
    ''',
      [medicationId, startDate.toIso8601String()],
    );

    final taken = await db.rawQuery(
      '''
      SELECT COUNT(*) as count 
      FROM medication_history 
      WHERE medication_id = ? 
      AND scheduled_time >= ?
      AND status = ?
    ''',
      [medicationId, startDate.toIso8601String(), MedicationStatus.taken],
    );

    final totalCount = total.first['count'] as int;
    final takenCount = taken.first['count'] as int;

    if (totalCount == 0) return 0.0;
    return (takenCount / totalCount) * 100;
  }

  // Calculate overall adherence rate
  Future<double> getOverallAdherence(int days) async {
    final db = await instance.database;
    final startDate = DateTime.now().subtract(Duration(days: days));

    final total = await db.rawQuery(
      '''
      SELECT COUNT(*) as count 
      FROM medication_history 
      WHERE scheduled_time >= ?
    ''',
      [startDate.toIso8601String()],
    );

    final taken = await db.rawQuery(
      '''
      SELECT COUNT(*) as count 
      FROM medication_history 
      WHERE scheduled_time >= ?
      AND status = ?
    ''',
      [startDate.toIso8601String(), MedicationStatus.taken],
    );

    final totalCount = total.first['count'] as int;
    final takenCount = taken.first['count'] as int;

    if (totalCount == 0) return 0.0;
    return (takenCount / totalCount) * 100;
  }

  // Close database
  Future close() async {
    final db = await instance.database;
    db.close();
  }

  // Delete all data (for testing/reset)
  Future<void> deleteAllData() async {
    final db = await instance.database;
    await db.delete('medication_history');
    await db.delete('medications');
  }
}
