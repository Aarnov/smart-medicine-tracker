
import 'package:flutter_riverpod/legacy.dart';
import 'package:hive/hive.dart';
import '../models/user.dart';

// The global provider
final userProvider = StateNotifierProvider<UserNotifier, User?>((ref) {
  return UserNotifier();
});

class UserNotifier extends StateNotifier<User?> {
  // We initialize the state instantly by checking the already-opened box
  UserNotifier() : super(Hive.box<User>('userBox').get('currentUser'));

  final String _boxName = 'userBox';

  Future<void> registerUser({
    required String name,
    required int age,
    required String gender,
  }) async {
    final box = Hive.box<User>(_boxName);
    final newUser = User(name: name, age: age, gender: gender);
    
    // Save to hard drive
    await box.put('currentUser', newUser);
    
    // Update UI state
    state = newUser;
  }

  Future<void> logout() async {
    final box = Hive.box<User>(_boxName);
    await box.delete('currentUser');
    state = null;
  }
}