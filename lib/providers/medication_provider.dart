import 'package:flutter/foundation.dart';
import '../models/medication.dart';
import '../models/medication_history.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class MedicationProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService.instance;
  final NotificationService _notificationService = NotificationService.instance;

  List<Medication> _medications = [];
  List<MedicationHistory> _todayHistory = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  List<Medication> get medications => _medications;
  List<Medication> get activeMedications =>
      _medications.where((med) => med.isActive).toList();
  List<MedicationHistory> get todayHistory => _todayHistory;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Initialize provider - load all data
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      try {
        await _notificationService.initialize();
        _notificationService.onNotificationAction = _handleNotificationAction;
      } catch (e) {
        debugPrint('Warning: Notification service failed to initialize: $e');
      }

      await loadMedications();
      await loadTodayHistory();
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed to initialize: $e';
      debugPrint('Error initializing MedicationProvider: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Handle notification actions (Take/Skip from notification)
  void _handleNotificationAction(String action, String? payload) {
    if (payload == null) return;

    try {
      // Parse payload: "medicationId:HH:MM"
      final parts = payload.split(':');
      if (parts.length < 2) {
        debugPrint('Invalid notification payload format: $payload');
        return;
      }

      final medicationId = int.parse(parts[0]);
      final hour = int.parse(parts[1]);
      final minute = int.parse(parts[2]);

      final now = DateTime.now();
      final scheduledTime = DateTime(now.year, now.month, now.day, hour, minute);

      if (action == 'take') {
        logMedicationDose(
          medicationId: medicationId,
          scheduledTime: scheduledTime,
          status: 'taken',
          takenTime: DateTime.now(),
        );
      } else if (action == 'skip') {
        logMedicationDose(
          medicationId: medicationId,
          scheduledTime: scheduledTime,
          status: 'skipped',
        );
      }
    } catch (e) {
      debugPrint('Error handling notification action: $e');
    }
  }

  // ==================== MEDICATION OPERATIONS ====================

  Future<void> loadMedications() async {
    try {
      _medications = await _dbService.getAllMedications();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load medications: $e';
      debugPrint('Error loading medications: $e');
    }
  }

  Future<bool> addMedication(Medication medication) async {
    _isLoading = true;
    notifyListeners();

    try {
      final newMedication = await _dbService.createMedication(medication);

      try {
        await _notificationService.scheduleMedicationNotification(newMedication);
      } catch (e) {
        debugPrint('Warning: Failed to schedule notifications: $e');
      }

      await _createTodayHistoryEntries(newMedication);
      await loadMedications();
      await loadTodayHistory();

      _errorMessage = null;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add medication: $e';
      debugPrint('Error adding medication: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateMedication(Medication medication) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _dbService.updateMedication(medication);

      try {
        await _notificationService.cancelMedicationNotifications(medication.id!);
        await _notificationService.scheduleMedicationNotification(medication);
      } catch (e) {
        debugPrint('Warning: Failed to reschedule notifications: $e');
      }

      await loadMedications();

      _errorMessage = null;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update medication: $e';
      debugPrint('Error updating medication: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteMedication(int medicationId) async {
    _isLoading = true;
    notifyListeners();

    try {
      try {
        await _notificationService.cancelMedicationNotifications(medicationId);
      } catch (e) {
        debugPrint('Warning: Failed to cancel notifications: $e');
      }

      await _dbService.deleteMedication(medicationId);
      await loadMedications();
      await loadTodayHistory();

      _errorMessage = null;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete medication: $e';
      debugPrint('Error deleting medication: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deactivateMedication(int medicationId) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _notificationService.cancelMedicationNotifications(medicationId);
      await _dbService.deactivateMedication(medicationId);
      await loadMedications();

      _errorMessage = null;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to deactivate medication: $e';
      debugPrint('Error deactivating medication: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ==================== HISTORY OPERATIONS ====================

  Future<void> loadTodayHistory() async {
    try {
      _todayHistory = await _dbService.getTodayHistory();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load history: $e';
      debugPrint('Error loading today history: $e');
    }
  }

  Future<void> _createTodayHistoryEntries(Medication medication) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (String time in medication.times) {
      final timeParts = time.split(':');
      final hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);

      final scheduledTime = DateTime(today.year, today.month, today.day, hour, minute);

      if (scheduledTime.isAfter(now)) {
        final history = MedicationHistory(
          medicationId: medication.id!,
          scheduledTime: scheduledTime,
          status: 'pending',
        );
        await _dbService.createHistory(history);
      }
    }
  }

  Future<bool> markMedicationTaken(int historyId, {String? notes}) async {
    try {
      await _dbService.markMedicationTaken(historyId, notes: notes);
      await loadTodayHistory();
      _errorMessage = null;
      return true;
    } catch (e) {
      _errorMessage = 'Failed to mark medication as taken: $e';
      debugPrint('Error marking medication taken: $e');
      return false;
    }
  }

  Future<bool> logMedicationDose({
    required int medicationId,
    required DateTime scheduledTime,
    required String status,
    DateTime? takenTime,
    String? notes,
  }) async {
    try {
      final history = MedicationHistory(
        medicationId: medicationId,
        scheduledTime: scheduledTime,
        takenTime: takenTime,
        status: status,
        notes: notes,
      );

      await _dbService.createHistory(history);
      await loadTodayHistory();

      _errorMessage = null;
      return true;
    } catch (e) {
      _errorMessage = 'Failed to log medication dose: $e';
      debugPrint('Error logging medication dose: $e');
      return false;
    }
  }

  Future<List<MedicationHistory>> getMedicationHistory(int medicationId) async {
    try {
      return await _dbService.getMedicationHistory(medicationId);
    } catch (e) {
      _errorMessage = 'Failed to get medication history: $e';
      debugPrint('Error getting medication history: $e');
      return [];
    }
  }

  Future<List<MedicationHistory>> getHistoryByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      return await _dbService.getHistoryByDateRange(startDate, endDate);
    } catch (e) {
      _errorMessage = 'Failed to get history by date range: $e';
      debugPrint('Error getting history by date range: $e');
      return [];
    }
  }

  // ==================== STATISTICS ====================

  Future<double> getMedicationAdherence(int medicationId, int days) async {
    try {
      return await _dbService.getMedicationAdherence(medicationId, days);
    } catch (e) {
      debugPrint('Error getting medication adherence: $e');
      return 0.0;
    }
  }

  Future<double> getOverallAdherence(int days) async {
    try {
      return await _dbService.getOverallAdherence(days);
    } catch (e) {
      debugPrint('Error getting overall adherence: $e');
      return 0.0;
    }
  }

  int getTodayScheduledCount() => _todayHistory.length;

  int getTodayTakenCount() =>
      _todayHistory.where((history) => history.status == MedicationStatus.taken).length;

  double getTodayAdherence() {
    final scheduled = getTodayScheduledCount();
    if (scheduled == 0) return 0.0;
    final taken = getTodayTakenCount();
    return (taken / scheduled) * 100;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> refresh() async {
    await loadMedications();
    await loadTodayHistory();
  }
}
