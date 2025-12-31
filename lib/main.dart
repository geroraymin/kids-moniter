import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'screens/mode_selection_screen.dart';
import 'providers/device_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Hive 초기화
  await Hive.initFlutter();
  await Hive.openBox('devices');
  await Hive.openBox('settings');
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DeviceProvider()),
      ],
      child: MaterialApp(
        title: 'KidsPilot',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: ColorScheme.dark(
            primary: const Color(0xFF3B82F6),
            secondary: const Color(0xFF8B5CF6),
            surface: const Color(0xFF0F172A),
            onSurface: Colors.white,
          ),
          scaffoldBackgroundColor: const Color(0xFF020617),
          cardTheme: const CardThemeData(
            color: Color(0xFF1E293B),
            elevation: 0,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF020617),
            elevation: 0,
          ),
        ),
        home: const ModeSelectionScreen(),
      ),
    );
  }
}
