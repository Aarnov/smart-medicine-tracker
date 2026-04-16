
import 'package:flutter_riverpod/legacy.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/medication.dart';
import '../services/notification_service.dart';
import '../models/medication_log.dart';

final medicationProvider = StateNotifierProvider<MedicationNotifier, List<Medication>>((ref) {
  return MedicationNotifier();
});

class MedicationNotifier extends StateNotifier<List<Medication>> {
  MedicationNotifier() : super([]) {
    _init();
  }

  final String _boxName = 'medications';
  Box<Medication>? _box;

  // Optimized initialization
  Future<void> _init() async {
    _box = await Hive.openBox<Medication>(_boxName);
    state = _box!.values.toList();
    
    // Watch for external changes (like background notification actions)
    _box!.listenable().addListener(() {
      if (mounted) state = _box!.values.toList();
    });
  }

  Future<Box<Medication>> _getBox() async {
    if (_box != null) return _box!;
    return await Hive.openBox<Medication>(_boxName);
  }

  Future<void> addMedication(Medication med) async {
    final box = await _getBox();
    await box.put(med.id, med);
    await NotificationService.scheduleMedication(med);
    state = box.values.toList();
  }

  Future<void> deleteMedication(String id) async {
    final box = await _getBox();
    await NotificationService.cancelMedication(id);
    await box.delete(id);
    state = box.values.toList();
  }

  // ✅ Consolidated and Fixed takeMedication
  Future<void> takeMedication(String id) async {
    final box = await _getBox();
    final med = box.get(id);

    if (med != null && med.inventoryCount > 0) {
      // 1. Create updated medication object
      final updatedMed = Medication(
        id: med.id,
        name: med.name,
        type: med.type,
        inventoryCount: med.inventoryCount - 1,
        scheduledTimes: med.scheduledTimes,
        frequencyType: med.frequencyType,
        specificDays: med.specificDays,
        startDate: med.startDate,
        endDate: med.endDate,
      );

      // 2. Persist updated stock
      await box.put(id, updatedMed);

      // 3. Create historical log entry for the report
      final logBox = await Hive.openBox<MedicationLog>('logs');
      final newLog = MedicationLog(
        medId: med.id,
        medName: med.name,
        timestamp: DateTime.now(),
        isTaken: true,
      );
      await logBox.add(newLog);

      // 4. Reschedule notifications (to update count in notification body)
      await NotificationService.scheduleMedication(updatedMed);

      // 5. Update local state
      state = box.values.toList();
    }
  }

  Future<void> updateMedication(Medication updatedMed) async {
    final box = await _getBox();

    // 1. Cancel old notifications first
    await NotificationService.cancelMedication(updatedMed.id);

    // 2. Save new data
    await box.put(updatedMed.id, updatedMed);

    // 3. Schedule new notifications based on updated frequency/time
    await NotificationService.scheduleMedication(updatedMed);

    // 4. Update UI
    state = box.values.toList();
  }
}