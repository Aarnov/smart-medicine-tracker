import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

enum MedType { pill, capsule, syrup, drops }

class Medication {
  final String id;
  final String name;
  final MedType type;
  final int inventoryCount;
  final List<TimeOfDay> scheduledTimes;

  Medication({
    required this.id,
    required this.name,
    required this.type,
    required this.inventoryCount,
    required this.scheduledTimes,
  });
}

// --- HIVE ADAPTERS ---
// These tell Hive exactly how to save our custom data to the device's hard drive.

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
    );
  }

  @override
  void write(BinaryWriter writer, Medication obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.name);
    writer.writeInt(obj.type.index);
    writer.writeInt(obj.inventoryCount);
    writer.writeList(obj.scheduledTimes);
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