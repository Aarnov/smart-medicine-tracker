import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:smart_medicine_tracker/models/medication_log.dart';
import 'package:smart_medicine_tracker/services/notification_service.dart';

import 'core/theme.dart';
import 'models/medication.dart';
import 'models/user.dart';
import 'providers/user_provider.dart';
import 'screens/auth/registration_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  // 1. Register Adapters
  Hive.registerAdapter(MedicationAdapter());    // ID 0
  Hive.registerAdapter(TimeOfDayAdapter());     // ID 1
  Hive.registerAdapter(MedicationLogAdapter()); // ID 2
  Hive.registerAdapter(UserAdapter());          // ID 3

  // 2. Open Boxes
  await Hive.openBox<Medication>('medications');
  await Hive.openBox<MedicationLog>('logs');
  await Hive.openBox<User>('userBox');

  runApp(const ProviderScope(child: SmartMedsApp()));
}

// 3. Change to ConsumerWidget so it can listen to the User Session
class SmartMedsApp extends ConsumerWidget {
  const SmartMedsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Check if a user exists in the local database
    final currentUser = ref.watch(userProvider);

    return MaterialApp(
      title: 'Smart Meds',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // 4. THE ROUTER LOGIC:
      home: currentUser == null 
          ? const RegistrationScreen() 
          : const DashboardScreen(),
    );
  }
}