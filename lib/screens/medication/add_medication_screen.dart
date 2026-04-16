import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/medication.dart';
import '../../providers/medication_provider.dart';

class AddEditMedicationScreen extends ConsumerStatefulWidget {
  final Medication? medication; // 👈 If null, it's ADD mode. If provided, it's EDIT mode.
  
  const AddEditMedicationScreen({super.key, this.medication});

  @override
  ConsumerState<AddEditMedicationScreen> createState() => _AddEditMedicationScreenState();
}

class _AddEditMedicationScreenState extends ConsumerState<AddEditMedicationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _countController = TextEditingController();

  String _selectedType = 'Pill';
  final List<String> _medTypes = ['Pill', 'Capsule', 'Syrup', 'Drops'];
  final List<TimeOfDay> _scheduledTimes = [];
  
  FrequencyType _selectedFrequency = FrequencyType.daily;
  final List<int> _selectedDays = [];
  final List<String> _weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  DateTimeRange? _selectedDateRange;

  @override
  void initState() {
    super.initState();
    // 👈 PRE-FILL DATA IF EDITING
    if (widget.medication != null) {
      final m = widget.medication!;
      _nameController.text = m.name;
      _countController.text = m.inventoryCount.toString();
      
      // Capitalize the first letter to match the UI strings
      _selectedType = '${m.type.name[0].toUpperCase()}${m.type.name.substring(1)}';
      
      _scheduledTimes.addAll(m.scheduledTimes);
      _selectedFrequency = m.frequencyType;
      _selectedDays.addAll(m.specificDays);
      if (m.startDate != null && m.endDate != null) {
        _selectedDateRange = DateTimeRange(start: m.startDate!, end: m.endDate!);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _countController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null && !_scheduledTimes.contains(picked)) {
      setState(() => _scheduledTimes.add(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.medication != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Medication' : 'Add Medication'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('MEDICATION DETAILS', style: _sectionHeaderStyle(theme)),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(labelText: 'Medication Name', hintText: 'e.g. Amoxicillin', prefixIcon: Icon(Icons.medication_outlined)),
                          validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _countController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Current Inventory', hintText: 'e.g. 30', prefixIcon: Icon(Icons.inventory_2_outlined)),
                          validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                Text('DELIVERY METHOD', style: _sectionHeaderStyle(theme)),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Row(
                      children: _medTypes.map((type) {
                        final isSelected = _selectedType == type;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedType = type),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(color: isSelected ? theme.colorScheme.primary : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                              child: Text(
                                type,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: isSelected ? Colors.white : const Color(0xFF64748B), fontWeight: isSelected ? FontWeight.bold : FontWeight.w500),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                Text('SCHEDULE FREQUENCY', style: _sectionHeaderStyle(theme)),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DropdownButtonFormField<FrequencyType>(
                          value: _selectedFrequency,
                          isExpanded: true,
                          decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 16)),
                          items: const [
                            DropdownMenuItem(value: FrequencyType.daily, child: Text('Every Day')),
                            DropdownMenuItem(value: FrequencyType.specificDays, child: Text('Specific Days')),
                            DropdownMenuItem(value: FrequencyType.dateRange, child: Text('Date Range', overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(value: FrequencyType.asNeeded, child: Text('As Needed (No alarms)', overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedFrequency = val);
                          },
                        ),
                        
                        if (_selectedFrequency == FrequencyType.specificDays) ...[
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8, runSpacing: 8,
                            children: List.generate(7, (index) {
                              final dayInt = index + 1;
                              final isSelected = _selectedDays.contains(dayInt);
                              return FilterChip(
                                label: Text(_weekDays[index]),
                                selected: isSelected,
                                selectedColor: theme.colorScheme.primary.withOpacity(0.2),
                                checkmarkColor: theme.colorScheme.primary,
                                onSelected: (bool selected) {
                                  setState(() { selected ? _selectedDays.add(dayInt) : _selectedDays.remove(dayInt); });
                                },
                              );
                            }),
                          ),
                        ],

                        if (_selectedFrequency == FrequencyType.dateRange) ...[
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final range = await showDateRangePicker(
                                context: context, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)),
                                builder: (context, child) => Theme(data: Theme.of(context).copyWith(colorScheme: ColorScheme.light(primary: theme.colorScheme.primary)), child: child!),
                              );
                              if (range != null) setState(() => _selectedDateRange = range);
                            },
                            icon: const Icon(Icons.date_range_rounded),
                            label: Text(_selectedDateRange == null
                                ? 'Select Start & End Dates'
                                : '${_selectedDateRange!.start.day}/${_selectedDateRange!.start.month} to ${_selectedDateRange!.end.day}/${_selectedDateRange!.end.month}'),
                            style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(16), side: BorderSide(color: theme.colorScheme.primary.withOpacity(0.5))),
                          ),
                        ]
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                if (_selectedFrequency != FrequencyType.asNeeded) ...[
                  Text('REMINDER TIMES', style: _sectionHeaderStyle(theme)),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_scheduledTimes.isEmpty)
                            const Padding(padding: EdgeInsets.only(bottom: 16.0), child: Text('No times scheduled yet.', style: TextStyle(color: Color(0xFF64748B)), textAlign: TextAlign.center))
                          else
                            Wrap(
                              spacing: 8, runSpacing: 8,
                              children: _scheduledTimes.map((time) {
                                return Chip(
                                  label: Text(time.format(context)),
                                  labelStyle: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
                                  backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                                  side: BorderSide(color: theme.colorScheme.primary.withOpacity(0.2)),
                                  deleteIcon: const Icon(Icons.close, size: 16),
                                  onDeleted: () => setState(() => _scheduledTimes.remove(time)),
                                );
                              }).toList(),
                            ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _pickTime, icon: const Icon(Icons.add_alarm_rounded), label: const Text('Add Time'),
                            style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.primary, side: BorderSide(color: theme.colorScheme.primary), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 48),
                ],

                ElevatedButton(
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      if (_selectedFrequency == FrequencyType.specificDays && _selectedDays.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select at least one day.'), backgroundColor: Color(0xFFEF4444)));
                        return;
                      }
                      if (_selectedFrequency == FrequencyType.dateRange && _selectedDateRange == null) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a date range.'), backgroundColor: Color(0xFFEF4444)));
                        return;
                      }
                      if (_selectedFrequency != FrequencyType.asNeeded && _scheduledTimes.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please add at least one reminder time.'), backgroundColor: Color(0xFFEF4444)));
                        return;
                      }

                      final newMed = Medication(
                        id: isEditing ? widget.medication!.id : DateTime.now().millisecondsSinceEpoch.toString(), // KEEP ID IF EDITING
                        name: _nameController.text,
                        type: MedType.values.firstWhere((e) => e.name.toLowerCase() == _selectedType.toLowerCase(), orElse: () => MedType.pill),
                        inventoryCount: int.parse(_countController.text),
                        scheduledTimes: List.from(_scheduledTimes),
                        frequencyType: _selectedFrequency,
                        specificDays: List.from(_selectedDays),
                        startDate: _selectedDateRange?.start,
                        endDate: _selectedDateRange?.end,
                      );

                      if (isEditing) {
                        ref.read(medicationProvider.notifier).updateMedication(newMed);
                      } else {
                        ref.read(medicationProvider.notifier).addMedication(newMed);
                      }
                      
                      Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary, minimumSize: const Size(double.infinity, 60),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(
                    isEditing ? 'Update Medication' : 'Save Medication',
                    style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  TextStyle _sectionHeaderStyle(ThemeData theme) {
    return theme.textTheme.bodySmall!.copyWith(fontWeight: FontWeight.w700, letterSpacing: 1.2, color: const Color(0xFF64748B));
  }
}