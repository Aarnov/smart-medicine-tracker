import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../models/medication.dart';
import '../../models/medication_log.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  bool _isScheduledDay(DateTime day, List<Medication> meds) {
    final checkDay = DateTime(day.year, day.month, day.day);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (var med in meds) {
      final dateAddedLong = int.tryParse(med.id) ?? 0;
      final dateAdded = DateTime.fromMillisecondsSinceEpoch(dateAddedLong);
      final normalizedAdded = DateTime(dateAdded.year, dateAdded.month, dateAdded.day);
      
      if (checkDay.isBefore(normalizedAdded)) continue;

      if (med.frequencyType == FrequencyType.daily) {
        // ✨ THE FIX: For Daily meds, only show markers for Today or the Past.
        // This keeps the future calendar clean.
        if (checkDay.isAfter(today)) continue;
        return true;
      }
      
      if (med.frequencyType == FrequencyType.specificDays) {
        if (med.specificDays.contains(day.weekday)) return true;
      }
      
      if (med.frequencyType == FrequencyType.dateRange && 
          med.startDate != null && med.endDate != null) {
        final start = DateTime(med.startDate!.year, med.startDate!.month, med.startDate!.day);
        final end = DateTime(med.endDate!.year, med.endDate!.month, med.endDate!.day);
        if ((checkDay.isAtSameMomentAs(start) || checkDay.isAfter(start)) && 
            (checkDay.isAtSameMomentAs(end) || checkDay.isBefore(end))) {
          return true;
        }
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Slate background
      appBar: AppBar(
        title: const Text('Medication History', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.5)),
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
      ),
      body: ValueListenableBuilder(
        valueListenable: Hive.box<MedicationLog>('logs').listenable(),
        builder: (context, Box<MedicationLog> logBox, _) {
          final medications = Hive.box<Medication>('medications').values.toList();
          final logs = logBox.values.toList();

          return Column(
            children: [
              // --- SECTION 1: GLASSMORPHIC CALENDAR ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Container(
                  padding: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(color: Colors.blueGrey.withOpacity(0.1), blurRadius: 30, offset: const Offset(0, 15))
                    ],
                  ),
                  child: TableCalendar(
                    firstDay: DateTime.now().subtract(const Duration(days: 365)),
                    lastDay: DateTime.now().add(const Duration(days: 365)),
                    focusedDay: _focusedDay,
                    calendarFormat: _calendarFormat,
                    headerStyle: const HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF1E293B)),
                      leftChevronIcon: Icon(Icons.chevron_left_rounded, color: Color(0xFF64748B)),
                      rightChevronIcon: Icon(Icons.chevron_right_rounded, color: Color(0xFF64748B)),
                    ),
                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay;
                      });
                    },
                    calendarBuilders: CalendarBuilders(
                      defaultBuilder: (context, day, focusedDay) {
                        final isScheduled = _isScheduledDay(day, medications);
                        final hasLog = logs.any((l) => isSameDay(l.timestamp, day));
                        final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
                        final isPast = day.isBefore(today);

                        if (isScheduled) {
                          Color statusColor = theme.colorScheme.primary;
                          if (isPast && !hasLog) statusColor = const Color(0xFFEF4444); // Missed
                          else if (hasLog) statusColor = const Color(0xFF10B981); // Taken

                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${day.day}',
                                  style: TextStyle(
                                    color: statusColor,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                // 👈 NEW GLOW BAR UI
                                Container(
                                  height: 4,
                                  width: 18,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [statusColor, statusColor.withOpacity(0.4)],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: [
                                      BoxShadow(color: statusColor.withOpacity(0.3), blurRadius: 4, offset: const Offset(0, 2))
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        return null;
                      },
                      selectedBuilder: (context, day, focusedDay) {
                        return Center(
                          child: Container(
                            height: 48,
                            width: 48,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [theme.colorScheme.primary, theme.colorScheme.secondary],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(color: theme.colorScheme.primary.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6))
                              ],
                            ),
                            child: Center(
                              child: Text(
                                '${day.day}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    onFormatChanged: (format) => setState(() => _calendarFormat = format),
                    onPageChanged: (focusedDay) => _focusedDay = focusedDay,
                  ),
                ),
              ),

              const SizedBox(height: 24),
              
              // LEGEND
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildLegendItem(theme.colorScheme.primary, 'Scheduled'),
                    _buildLegendItem(const Color(0xFF10B981), 'Completed'),
                    _buildLegendItem(const Color(0xFFEF4444), 'Missed'),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // --- SECTION 3: ACTIVITY FEED ---
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(50), topRight: Radius.circular(50)),
                  ),
                  child: _buildDayDetails(_selectedDay!, logs),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 16, height: 4, 
          decoration: BoxDecoration(
            color: color, 
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 4)]
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w900, letterSpacing: 0.5)),
      ],
    );
  }

  Widget _buildDayDetails(DateTime day, List<MedicationLog> logs) {
    final dayLogs = logs.where((l) => isSameDay(l.timestamp, day)).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 32),
      children: [
        Row(
          children: [
            const Icon(Icons.history_toggle_off_rounded, color: Color(0xFF0F172A), size: 28),
            const SizedBox(width: 12),
            Text(
              DateFormat('EEEE, MMM dd').format(day),
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Color(0xFF0F172A), letterSpacing: -0.5),
            ),
          ],
        ),
        const SizedBox(height: 32),
        if (dayLogs.isEmpty)
          Center(
            child: Column(
              children: [
                const SizedBox(height: 40),
                Icon(Icons.spa_outlined, size: 80, color: const Color(0xFFCBD5E1).withOpacity(0.5)),
                const SizedBox(height: 20),
                const Text('No medication activity found.', style: TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.w600, fontSize: 16)),
              ],
            ),
          )
        else
          ...dayLogs.map((log) => Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.1), shape: BoxShape.circle),
                  child: const Icon(Icons.done_all_rounded, color: Color(0xFF10B981), size: 20),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(log.medName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: Color(0xFF1E293B))),
                      const SizedBox(height: 4),
                      Text('Logged at ${DateFormat('hh:mm a').format(log.timestamp)}', style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w700, fontSize: 13)),
                    ],
                  ),
                ),
                const Text('TAKEN', style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1)),
              ],
            ),
          )),
      ],
    );
  }
}