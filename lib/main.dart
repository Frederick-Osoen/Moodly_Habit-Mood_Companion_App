import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart'; // <--- 1. WAJIB IMPORT INI

import 'auth/login_page.dart';
import 'home/home_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 2. Init Supabase
  await Supabase.initialize(
    // Pastikan URL dan Key ini sesuai dengan milikmu
    url: 'https://cffwmycekyhavvatlafd.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImNmZndteWNla3loYXZ2YXRsYWZkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjU2MzA0NjAsImV4cCI6MjA4MTIwNjQ2MH0.2Hl_PkBKfqYs_v56kWPSdhY2OhedPTIH44Rm4v2uKCg',
  );

  // 3. 🔥 FIX ERROR: Init Format Tanggal Indonesia 🔥
  // Ini mendownload data format tanggal (Senin, Selasa, Januari, dsb)
  await initializeDateFormatting('id_ID', null);

  // 4. Cek apakah sudah ada user yang login?
  final session = Supabase.instance.client.auth.currentSession;
  final isLoggedIn = session != null;

  // 5. Kirim status login ke MyApp
  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;

  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MoodLy',
      
      // 🔥 TEMA CORAL SUNSET (Fixed for Flutter 3.27+) 🔥
      theme: ThemeData(
        useMaterial3: true,
        // Palet Warna: Coral & Peach
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF6F61), // Coral Vivid
          primary: const Color(0xFFFF6F61),
          secondary: const Color(0xFFFFB74D), // Orange lembut
          surface: const Color(0xFFFFF5F2),   // BACKGROUND: Soft Peach
        ),
        
        // Background Aplikasi
        scaffoldBackgroundColor: const Color(0xFFFFF5F2),
        
        // Style AppBar
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: Color(0xFF2D3436), // Hitam soft
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
          iconTheme: IconThemeData(color: Color(0xFF2D3436)),
        ),
        
        // Tombol
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF6F61), // Coral
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        
        // Floating Button
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFFFF6F61),
          foregroundColor: Colors.white,
        ),

        // Style Card
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),

      home: isLoggedIn ? const HomePage() : const LoginPage(),
    );
  }
}