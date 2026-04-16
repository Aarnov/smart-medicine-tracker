import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_medicine_tracker/providers/user_provider.dart';
import 'package:smart_medicine_tracker/screens/medication/add_medication_screen.dart';
import 'package:smart_medicine_tracker/screens/medication_detail_screen.dart';
import 'package:smart_medicine_tracker/screens/report_screen.dart';
import 'package:smart_medicine_tracker/services/notification_service.dart';
import '../../providers/medication_provider.dart';
import '../../models/medication.dart';


class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await NotificationService.initialize();
      final meds = ref.read(medicationProvider);
      await NotificationService.scheduleAll(meds);

      ref.listen(medicationProvider, (previous, next) async {
        await NotificationService.scheduleAll(next);
      });
    });
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String _getFrequencyLabel(Medication med) {
    switch (med.frequencyType) {
      case FrequencyType.daily: return 'DAILY';
      case FrequencyType.specificDays:
        final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        if (med.specificDays.isEmpty) return 'NO DAYS';
        if (med.specificDays.length <= 3) {
          return med.specificDays.map((d) => days[d - 1]).join(', ').toUpperCase();
        }
        return '${med.specificDays.length} DAYS/WK';
      case FrequencyType.dateRange:
        if (med.startDate != null && med.endDate != null) {
          return '${med.startDate!.day}/${med.startDate!.month} - ${med.endDate!.day}/${med.endDate!.month}';
        }
        return 'TEMP RANGE';
      case FrequencyType.asNeeded: return 'AS NEEDED';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final medications = ref.watch(medicationProvider);
    final user = ref.watch(userProvider);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_getGreeting(), style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(user?.name ?? 'Health Hero', style: theme.textTheme.displaySmall?.copyWith(fontSize: 28)),
                      ],
                      
                    ),
                    
                    // Look for this section in your CustomScrollView -> SliverToBoxAdapter
GestureDetector(
  onTap: () {
    // 📊 Navigate to the Report Screen when profile icon is clicked
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ReportScreen()),
    );
  },
  child: Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: const Color(0xFFE2E8F0)),
      color: theme.colorScheme.primary.withOpacity(0.05), // Added slight background for better UI
    ),
    child: Icon(
      Icons.person_outline_rounded, 
      color: theme.colorScheme.primary, 
      size: 28,
    ),
  ),
),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _buildStatStrip(theme, medications),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Text('Your Medications', style: theme.textTheme.titleMedium?.copyWith(fontSize: 18)),
              ),
            ),
            if (medications.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.medication_outlined, size: 64, color: Color(0xFFE2E8F0)),
                      const SizedBox(height: 16),
                      Text('No medications added yet', style: theme.textTheme.titleMedium?.copyWith(color: const Color(0xFF64748B))),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final med = medications[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          clipBehavior: Clip.antiAlias, // Important for InkWell ripple
                          child: InkWell(
                            onTap: () {
                              Navigator.push(context, MaterialPageRoute(builder: (context) => MedicationDetailScreen(medId: med.id)));
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: theme.colorScheme.primary.withOpacity(0.1),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Icon(Icons.medication_rounded, color: theme.colorScheme.primary),
                                            ),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(med.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                                  const SizedBox(height: 8),
                                                  // 👉 Wrap prevents horizontal overflow
                                                  Wrap(
                                                    spacing: 6,
                                                    runSpacing: 6,
                                                    children: [
                                                      _Badge(text: med.type.name.toUpperCase(), theme: theme),
                                                      _Badge(text: _getFrequencyLabel(med), theme: theme),
                                                      _Badge(text: 'Stock: ${med.inventoryCount}', theme: theme, isWarning: med.inventoryCount <= 5),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  const Divider(color: Color(0xFFF1F5F9), height: 1),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            const Icon(Icons.access_time_filled, size: 16, color: Color(0xFF64748B)),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                med.frequencyType == FrequencyType.asNeeded 
                                                    ? 'As Needed'
                                                    : med.scheduledTimes.isNotEmpty
                                                        ? 'Next: ${med.scheduledTimes.first.format(context)}'
                                                        : 'No time set',
                                                style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      ElevatedButton.icon(
                                        onPressed: med.inventoryCount > 0
                                            ? () async {
                                                ref.read(medicationProvider.notifier).takeMedication(med.id);
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    SnackBar(content: Text('Logged ${med.name}'), backgroundColor: theme.colorScheme.primary),
                                                  );
                                                }
                                              }
                                            : null,
                                        icon: const Icon(Icons.check_circle_outline, size: 18),
                                        label: const Text('Take Now', style: TextStyle(fontWeight: FontWeight.bold)),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                                          foregroundColor: theme.colorScheme.primary,
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                    childCount: medications.length,
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const AddEditMedicationScreen()));
        },
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Med', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildStatStrip(ThemeData theme, List medications) {
    final totalTracked = medications.length;
    final lowStock = medications.where((m) => m.inventoryCount <= 5).length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _StatItem(value: totalTracked.toString(), label: 'Tracked', icon: Icons.medication_rounded, color: theme.colorScheme.primary),
          Container(height: 40, width: 1, color: const Color(0xFFE2E8F0)),
          _StatItem(value: lowStock.toString(), label: 'Low Stock', icon: Icons.warning_amber_rounded, color: const Color(0xFFF59E0B)),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _StatItem({required this.value, required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 8),
            Text(value, style: theme.textTheme.displaySmall?.copyWith(fontSize: 24, color: theme.colorScheme.onSurface)),
          ],
        ),
        const SizedBox(height: 4),
        Text(label.toUpperCase(), style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 1, color: const Color(0xFF64748B))),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final ThemeData theme;
  final bool isWarning;

  const _Badge({required this.text, required this.theme, this.isWarning = false});

  @override
  Widget build(BuildContext context) {
    final color = isWarning ? const Color(0xFFEF4444) : theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}