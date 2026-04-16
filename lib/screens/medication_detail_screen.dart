import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_medicine_tracker/screens/medication/add_medication_screen.dart';
import '../../models/medication.dart';
import '../../providers/medication_provider.dart';
import '../../services/notification_service.dart';


class MedicationDetailScreen extends ConsumerWidget {
  final String medId;
  const MedicationDetailScreen({super.key, required this.medId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    
    // Watch the provider to get real-time updates for this specific medication
    final medications = ref.watch(medicationProvider);
    final medIndex = medications.indexWhere((m) => m.id == medId);
    
    if (medIndex == -1) {
      return const Scaffold(body: Center(child: Text('Medication not found')));
    }
    final med = medications[medIndex];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => AddEditMedicationScreen(medication: med)),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () async {
              await NotificationService.cancelMedication(med.id);
              ref.read(medicationProvider.notifier).deleteMedication(med.id);
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Section: Icon & Name
            Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.medication_rounded, size: 64, color: theme.colorScheme.primary),
                  ),
                  const SizedBox(height: 16),
                  Text(med.name, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Type: ${med.type.name.toUpperCase()}', style: const TextStyle(color: Color(0xFF64748B), fontSize: 16)),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // Inventory Manager
            Text('INVENTORY', style: _sectionHeaderStyle(theme)),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Current Stock', style: TextStyle(color: Color(0xFF64748B))),
                        const SizedBox(height: 4),
                        Text(
                          '${med.inventoryCount}',
                          style: TextStyle(
                            fontSize: 32, 
                            fontWeight: FontWeight.bold,
                            color: med.inventoryCount <= 5 ? Colors.red : Colors.black,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton.filledTonal(
                          onPressed: med.inventoryCount > 0 ? () {
                            final updatedMed = Medication(
                              id: med.id, name: med.name, type: med.type,
                              inventoryCount: med.inventoryCount - 1,
                              scheduledTimes: med.scheduledTimes, frequencyType: med.frequencyType,
                              specificDays: med.specificDays, startDate: med.startDate, endDate: med.endDate,
                            );
                            ref.read(medicationProvider.notifier).updateMedication(updatedMed);
                          } : null,
                          icon: const Icon(Icons.remove),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          onPressed: () {
                            final updatedMed = Medication(
                              id: med.id, name: med.name, type: med.type,
                              inventoryCount: med.inventoryCount + 1,
                              scheduledTimes: med.scheduledTimes, frequencyType: med.frequencyType,
                              specificDays: med.specificDays, startDate: med.startDate, endDate: med.endDate,
                            );
                            ref.read(medicationProvider.notifier).updateMedication(updatedMed);
                          },
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    )
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Schedule Details
            Text('SCHEDULE', style: _sectionHeaderStyle(theme)),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDetailRow(Icons.calendar_today, 'Frequency', med.frequencyType.name.toUpperCase()),
                    const Divider(height: 32),
                    _buildDetailRow(Icons.access_time_filled, 'Reminder Times', 
                      med.scheduledTimes.isEmpty ? 'None set' : med.scheduledTimes.map((t) => t.format(context)).join(', ')
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF64748B)),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ],
    );
  }

  TextStyle _sectionHeaderStyle(ThemeData theme) {
    return theme.textTheme.bodySmall!.copyWith(fontWeight: FontWeight.w700, letterSpacing: 1.2, color: const Color(0xFF64748B));
  }
}