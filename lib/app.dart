import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';

class GurpsCompanionApp extends StatelessWidget {
  const GurpsCompanionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GURPS Companion',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF455A64),
          brightness: Brightness.light,
        ),
      ),

      home: const HomeScreen(),
    );
  }
}