class MedicationHistory {
  final int? id;
  final int medicationId;
  final DateTime scheduledTime;
  final DateTime? takenTime;
  final String status; // 'taken', 'missed', 'skipped'
  final String? notes;
  final DateTime createdAt;

  MedicationHistory({
    this.id,
    required this.medicationId,
    required this.scheduledTime,
    this.takenTime,
    required this.status,
    this.notes,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  // Convert MedicationHistory object to Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'medication_id': medicationId,
      'scheduled_time': scheduledTime.toIso8601String(),
      'taken_time': takenTime?.toIso8601String(),
      'status': status,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  // Create MedicationHistory object from Map (database query result)
  factory MedicationHistory.fromMap(Map<String, dynamic> map) {
    return MedicationHistory(
      id: map['id'] as int?,
      medicationId: map['medication_id'] as int,
      scheduledTime: DateTime.parse(map['scheduled_time'] as String),
      takenTime: map['taken_time'] != null
          ? DateTime.parse(map['taken_time'] as String)
          : null,
      status: map['status'] as String,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  // Create a copy of MedicationHistory with updated fields
  MedicationHistory copyWith({
    int? id,
    int? medicationId,
    DateTime? scheduledTime,
    DateTime? takenTime,
    String? status,
    String? notes,
    DateTime? createdAt,
  }) {
    return MedicationHistory(
      id: id ?? this.id,
      medicationId: medicationId ?? this.medicationId,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      takenTime: takenTime ?? this.takenTime,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // Check if medication was taken on time (within 30 minutes of scheduled time)
  bool wasTakenOnTime() {
    if (takenTime == null || status != 'taken') return false;
    final difference = takenTime!.difference(scheduledTime).abs();
    return difference.inMinutes <= 30;
  }

  // Get delay in minutes (if taken late)
  int? getDelayMinutes() {
    if (takenTime == null || status != 'taken') return null;
    final difference = takenTime!.difference(scheduledTime);
    return difference.isNegative ? 0 : difference.inMinutes;
  }

  // Convert to JSON for debugging
  @override
  String toString() {
    return 'MedicationHistory(id: $id, medicationId: $medicationId, scheduledTime: $scheduledTime, status: $status)';
  }
}

// Status constants for type safety
class MedicationStatus {
  static const String taken = 'taken';
  static const String missed = 'missed';
  static const String skipped = 'skipped';
}
