import 'package:hive/hive.dart';

@HiveType(typeId: 2) // Using typeId 2 to avoid conflict with Medication(0) and TimeOfDay(1)
class MedicationLog extends HiveObject {
  @HiveField(0)
  final String medId;

  @HiveField(1)
  final String medName;

  @HiveField(2)
  final DateTime timestamp;

  @HiveField(3)
  final bool isTaken; // true = Taken, false = Missed (for future implementation)

  MedicationLog({
    required this.medId,
    required this.medName,
    required this.timestamp,
    this.isTaken = true,
  });
}

// --- HIVE ADAPTER ---
class MedicationLogAdapter extends TypeAdapter<MedicationLog> {
  @override
  final int typeId = 2;

  @override
  MedicationLog read(BinaryReader reader) {
    return MedicationLog(
      medId: reader.readString(),
      medName: reader.readString(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(reader.readInt()),
      isTaken: reader.readBool(),
    );
  }

  @override
  void write(BinaryWriter writer, MedicationLog obj) {
    writer.writeString(obj.medId);
    writer.writeString(obj.medName);
    writer.writeInt(obj.timestamp.millisecondsSinceEpoch);
    writer.writeBool(obj.isTaken);
  }
}