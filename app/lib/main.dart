import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'views/dashboard_screen.dart';
import 'services/export_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await ExportService.database;
  
  runApp(const EcoAuditApp());
}

class EcoAuditApp extends StatelessWidget {
  const EcoAuditApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Eco-Audit',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B0F19),
        primaryColor: const Color(0xFF10B981),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F172A),
          elevation: 0,
        ),
        textTheme: GoogleFonts.interTextTheme(
          ThemeData.dark().textTheme,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          labelStyle: TextStyle(color: Color(0xFF64748B)),
          enabledBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: Color(0xFF1E293B)),
          ),
          focusedBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: Color(0xFF06B6D4)),
          ),
        ),
        sliderTheme: SliderThemeData(
          activeTrackColor: const Color(0xFF06B6D4),
          inactiveTrackColor: const Color(0xFF1E293B),
          thumbColor: const Color(0xFF06B6D4),
          overlayColor: const Color(0xFF06B6D4).withOpacity(0.2),
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}
