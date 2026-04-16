import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

enum MedType { pill, capsule, syrup, drops }
enum FrequencyType { daily, specificDays, dateRange, asNeeded }

class Medication {
  final String id;
  final String name;
  final MedType type;
  final int inventoryCount;
  final List<TimeOfDay> scheduledTimes;
  final FrequencyType frequencyType;
  final List<int> specificDays; // 1 = Monday, 7 = Sunday
  final DateTime? startDate;
  final DateTime? endDate;

  Medication({
    required this.id,
    required this.name,
    required this.type,
    required this.inventoryCount,
    required this.scheduledTimes,
    this.frequencyType = FrequencyType.daily,
    this.specificDays = const [],
    this.startDate,
    this.endDate,
  });
}

// --- HIVE ADAPTERS ---
class MedicationAdapter extends TypeAdapter<Medication> {
  @override
  final int typeId = 0;

  @override
  Medication read(BinaryReader reader) {
    return Medication(
      id: reader.readString(),
      name: reader.readString(),
      type: MedType.values[reader.readInt()],
      inventoryCount: reader.readInt(),
      scheduledTimes: (reader.readList()).cast<TimeOfDay>(),
      frequencyType: FrequencyType.values[reader.readInt()],
      specificDays: (reader.readList()).cast<int>(),
      startDate: reader.readBool() ? DateTime.fromMillisecondsSinceEpoch(reader.readInt()) : null,
      endDate: reader.readBool() ? DateTime.fromMillisecondsSinceEpoch(reader.readInt()) : null,
    );
  }

  @override
  void write(BinaryWriter writer, Medication obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.name);
    writer.writeInt(obj.type.index);
    writer.writeInt(obj.inventoryCount);
    writer.writeList(obj.scheduledTimes);
    writer.writeInt(obj.frequencyType.index);
    writer.writeList(obj.specificDays);
    
    writer.writeBool(obj.startDate != null);
    if (obj.startDate != null) writer.writeInt(obj.startDate!.millisecondsSinceEpoch);
    
    writer.writeBool(obj.endDate != null);
    if (obj.endDate != null) writer.writeInt(obj.endDate!.millisecondsSinceEpoch);
  }
}

class TimeOfDayAdapter extends TypeAdapter<TimeOfDay> {
  @override
  final int typeId = 1;

  @override
  TimeOfDay read(BinaryReader reader) {
    return TimeOfDay(hour: reader.readInt(), minute: reader.readInt());
  }

  @override
  void write(BinaryWriter writer, TimeOfDay obj) {
    writer.writeInt(obj.hour);
    writer.writeInt(obj.minute);
  }
}