import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:smart_medicine_tracker/services/notification_service.dart';

import 'core/theme.dart';
import 'models/medication.dart';
import 'models/user.dart';
import 'providers/user_provider.dart';
import 'screens/auth/registration_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  
  // 1. Initialize Hive & Adapters
  await Hive.initFlutter();
  Hive.registerAdapter(TimeOfDayAdapter());
  Hive.registerAdapter(MedicationAdapter());
  Hive.registerAdapter(UserAdapter());

  // 2. Pre-open the boxes to make data instantly available to our providers
  await Hive.openBox<User>('userBox');
  await Hive.openBox<Medication>('medicationsBox');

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