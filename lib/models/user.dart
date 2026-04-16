import 'package:hive/hive.dart';

class User {
  final String name;
  final int age;
  final String gender;

  User({
    required this.name,
    required this.age,
    required this.gender,
  });
}

// --- HIVE ADAPTER ---
class UserAdapter extends TypeAdapter<User> {
  @override
  final int typeId = 3; // IDs 0 and 1 are used by Medication and TimeOfDay

  @override
  User read(BinaryReader reader) {
    return User(
      name: reader.readString(),
      age: reader.readInt(),
      gender: reader.readString(),
    );
  }

  @override
  void write(BinaryWriter writer, User obj) {
    writer.writeString(obj.name);
    writer.writeInt(obj.age);
    writer.writeString(obj.gender);
  }
}