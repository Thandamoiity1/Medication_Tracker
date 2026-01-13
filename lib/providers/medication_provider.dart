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
      // Try to initialize notifications, but don't fail if it doesn't work
      try {
        await _notificationService.initialize();
      } catch (e) {
        debugPrint('Warning: Notification service failed to initialize: $e');
        // Continue anyway - notifications are optional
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

  // ==================== MEDICATION OPERATIONS ====================

  // Load all medications from database
  Future<void> loadMedications() async {
    try {
      _medications = await _dbService.getAllMedications();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load medications: $e';
      debugPrint('Error loading medications: $e');
    }
  }

  // Add a new medication
  Future<bool> addMedication(Medication medication) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Save to database
      final newMedication = await _dbService.createMedication(medication);

      // Try to schedule notifications, but don't fail if it doesn't work
      try {
        await _notificationService.scheduleMedicationNotification(
          newMedication,
        );
      } catch (e) {
        debugPrint('Warning: Failed to schedule notifications: $e');
        // Continue anyway - notifications are optional
      }

      // Create initial scheduled history entries for today
      await _createTodayHistoryEntries(newMedication);

      // Reload data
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

  // Update existing medication
  Future<bool> updateMedication(Medication medication) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Update in database
      await _dbService.updateMedication(medication);

      // Reschedule notifications
      await _notificationService.cancelMedicationNotifications(medication.id!);
      await _notificationService.scheduleMedicationNotification(medication);

      // Reload data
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

  // Delete medication
  Future<bool> deleteMedication(int medicationId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Cancel notifications
      await _notificationService.cancelMedicationNotifications(medicationId);

      // Delete from database
      await _dbService.deleteMedication(medicationId);

      // Reload data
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

  // Deactivate medication (soft delete)
  Future<bool> deactivateMedication(int medicationId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Cancel notifications
      await _notificationService.cancelMedicationNotifications(medicationId);

      // Deactivate in database
      await _dbService.deactivateMedication(medicationId);

      // Reload data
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

  // Load today's medication history
  Future<void> loadTodayHistory() async {
    try {
      _todayHistory = await _dbService.getTodayHistory();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load history: $e';
      debugPrint('Error loading today history: $e');
    }
  }

  // Create history entries for today's doses
  Future<void> _createTodayHistoryEntries(Medication medication) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (String time in medication.times) {
      final timeParts = time.split(':');
      final hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);

      final scheduledTime = DateTime(
        today.year,
        today.month,
        today.day,
        hour,
        minute,
      );

      // Only create if the time hasn't passed yet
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

  // Mark medication as taken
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

  // Log a medication dose (create history entry)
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

  // Get history for specific medication
  Future<List<MedicationHistory>> getMedicationHistory(int medicationId) async {
    try {
      return await _dbService.getMedicationHistory(medicationId);
    } catch (e) {
      _errorMessage = 'Failed to get medication history: $e';
      debugPrint('Error getting medication history: $e');
      return [];
    }
  }

  // Get history for date range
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

  // Get adherence rate for a specific medication
  Future<double> getMedicationAdherence(int medicationId, int days) async {
    try {
      return await _dbService.getMedicationAdherence(medicationId, days);
    } catch (e) {
      debugPrint('Error getting medication adherence: $e');
      return 0.0;
    }
  }

  // Get overall adherence rate
  Future<double> getOverallAdherence(int days) async {
    try {
      return await _dbService.getOverallAdherence(days);
    } catch (e) {
      debugPrint('Error getting overall adherence: $e');
      return 0.0;
    }
  }

  // Get today's scheduled doses count
  int getTodayScheduledCount() {
    return _todayHistory.length;
  }

  // Get today's taken doses count
  int getTodayTakenCount() {
    return _todayHistory
        .where((history) => history.status == MedicationStatus.taken)
        .length;
  }

  // Get today's adherence percentage
  double getTodayAdherence() {
    final scheduled = getTodayScheduledCount();
    if (scheduled == 0) return 0.0;
    final taken = getTodayTakenCount();
    return (taken / scheduled) * 100;
  }

  // ==================== UTILITY METHODS ====================

  // Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Refresh all data
  Future<void> refresh() async {
    await loadMedications();
    await loadTodayHistory();
  }
}
