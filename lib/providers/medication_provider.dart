
import 'package:flutter_riverpod/legacy.dart';
import 'package:hive/hive.dart';
import '../models/medication.dart';
import '../services/notification_service.dart'; // Import your service

// The global provider we will use in our UI
final medicationProvider = StateNotifierProvider<MedicationNotifier, List<Medication>>((ref) {
  return MedicationNotifier();
});

class MedicationNotifier extends StateNotifier<List<Medication>> {
  MedicationNotifier() : super([]) {
    _loadMedications();
  }

  final String _boxName = 'medicationsBox';

  Future<void> _loadMedications() async {
    final box = await Hive.openBox<Medication>(_boxName);
    state = box.values.toList();
  }

  Future<void> addMedication(Medication med) async {
    final box = await Hive.openBox<Medication>(_boxName);
    await box.put(med.id, med);
    
    // --- CRITICAL CHANGE ---
    // Schedule the notification for this new medication
    await NotificationService.scheduleMedication(med);
    
    state = [...state, med]; // Updates the UI instantly
  }

  Future<void> deleteMedication(String id) async {
    final box = await Hive.openBox<Medication>(_boxName);
    
    // --- CRITICAL CHANGE ---
    // Cancel the notification before deleting from DB
    await NotificationService.cancelMedication(id);
    
    await box.delete(id);
    state = state.where((med) => med.id != id).toList();
  }

  Future<void> takeMedication(String id) async {
    final box = Hive.box<Medication>(_boxName);
    final med = box.get(id);
    
    if (med != null && med.inventoryCount > 0) {
      final updatedMed = Medication(
        id: med.id,
        name: med.name,
        type: med.type,
        inventoryCount: med.inventoryCount - 1,
        scheduledTimes: med.scheduledTimes,
      );
      
      await box.put(id, updatedMed);
      
      // Update the notification with the new inventory count
      // This ensures the next notification says the correct stock left
      await NotificationService.scheduleMedication(updatedMed);
      
      state = [
        for (final m in state)
          if (m.id == id) updatedMed else m
      ];
    }
  }
}