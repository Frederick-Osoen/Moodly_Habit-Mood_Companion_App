import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:confetti/confetti.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';

import '../mood/mood_page.dart';
import '../mood/mood_history_page.dart';
import '../auth/login_page.dart';
import '../habit/add_habit_page.dart';
import '../habit/daily_habit_list.dart';
import '../profile/profile_page.dart';
import '../insight/insight_page.dart';
import '../utils/date_helper.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  String? userName;
  bool loading = true;
  String? todayMood;
  String? todayNote;

  bool moodLoading = true;
  late ConfettiController _confettiController;
  final GlobalKey<DailyHabitListState> _habitListKey = GlobalKey();

  // Animation Controllers
  late AnimationController _emojiController;
  late Animation<Offset>
  _emojiAnimation; // Variabel baru untuk animasi yang lebih smooth

  @override
  void initState() {
    super.initState();

    // Confetti Setup
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );

    // --- FIX ANIMASI EMOJI BIAR SMOOTH ---
    _emojiController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2), // Durasi 1 siklus naik-turun
    )..repeat(reverse: true);

    // Kita tambahkan Curve (Lengkungan) biar gerakannya luwes
    _emojiAnimation =
        Tween<Offset>(
          begin: const Offset(0, 0.05), // Mulai agak bawah
          end: const Offset(0, -0.05), // Naik agak atas
        ).animate(
          CurvedAnimation(
            parent: _emojiController,
            curve: Curves
                .easeInOut, // RAHASIA SMOOTH: Pelan di ujung, cepat di tengah
          ),
        );

    _loadUserName();
    _loadTodayMood();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _emojiController.dispose();
    super.dispose();
  }

  Future<void> _loadUserName() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final profile = await supabase
          .from('profiles')
          .select('name')
          .eq('id', user.id)
          .single();

      if (mounted) {
        setState(() {
          userName = profile['name'];
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _loadTodayMood() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      if (user == null) return;

      // Gunakan date_helper jika sudah refactor, atau logic manual ini
      final now = DateTime.now();
      final dateOnly = DateTime(
        now.year,
        now.month,
        now.day,
      ).toIso8601String().substring(0, 10);

      // debugPrint('📅 TODAY DATE = $dateOnly'); // Debugging

      final response = await supabase
          .from('moods')
          .select('mood, date, note')
          .eq('user_id', user.id)
          .eq('date', dateOnly)
          .limit(1);

      if (mounted) {
        if (response.isNotEmpty) {
          // KASUS 1: Data Ditemukan -> Tampilkan
          setState(() {
            todayMood = response.first['mood'];
            todayNote = response.first['note']; // Simpan note
            moodLoading = false;
          });
          _confettiController.play();
        } else {
          // KASUS 2: Data Tidak Ditemukan / Sudah Dihapus
          // debugPrint('⚠️ TIDAK ADA MOOD HARI INI');

          setState(() {
            todayMood = null; // 🔥 WAJIB DI-RESET KE NULL
            todayNote = null;
            moodLoading = false;
          });
        }
      }
    } catch (e) {
      debugPrint('❌ ERROR LOAD TODAY MOOD: $e');
      if (mounted) setState(() => moodLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Warna Default (Kalau belum ada mood): Peach sangat muda ke Pink tipis
    List<Color> gradientColors = todayMood != null
        ? (moodGradients[todayMood] ??
              [const Color(0xFFFFF5F2), const Color(0xFFFFE0B2)])
        : [const Color(0xFFFFF8E1), const Color(0xFFFFE0B2)];

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // 1. ANIMATED BACKGROUND (Ripple Effect - Pastel)
          AnimatedGradientBg(colors: gradientColors),

          // 2. CONFETTI LAYER
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                Color(0xFFFF6F61), // Coral
                Color(0xFF64B5F6), // Soft Blue
                Color(0xFF81C784), // Soft Green
                Color(0xFFFFD54F), // Soft Yellow
              ],
            ),
          ),

          // 3. MAIN CONTENT
          SafeArea(
            child: loading || moodLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 20),

                          // --- HEADER ---
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _getGreeting(),
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      color: Colors.black54,
                                    ),
                                  ),
                                  Text(
                                    userName ?? 'User',
                                    style: GoogleFonts.poppins(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                              GestureDetector(
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const ProfilePage(),
                                    ),
                                  );
                                  _loadUserName();
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.8),
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.05),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                  child: const CircleAvatar(
                                    radius: 24,
                                    backgroundColor: Colors.white,
                                    child: Icon(
                                      Icons.person,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 40),

                          // --- MOOD SECTION (SMOOTH ANIMATION) ---
                          Center(
                            child: Column(
                              children: [
                                if (todayMood != null) ...[
                                  // EMOJI Animasi
                                  SlideTransition(
                                    // Pake animasi yang sudah di-smooth-kan di initState
                                    position: _emojiAnimation,
                                    child: Text(
                                      moodEmoji[todayMood] ?? '❓',
                                      style: const TextStyle(fontSize: 100),
                                    ),
                                  ),

                                  const SizedBox(height: 10),

                                  // Nama Mood
                                  Text(
                                    "Mood Kamu: ${todayMood!.toUpperCase()}",
                                    style: GoogleFonts.poppins(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                      letterSpacing: 1.2,
                                    ),
                                  ),

                                  if (todayNote != null && todayNote!.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 20,),
                                      child: Text(
                                        '"$todayNote"',
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          fontStyle: FontStyle.italic, // Miring biar estetik kutipan
                                          color: Colors.black54,
                                        ),
                                        maxLines: 2, // Batasi 2 baris biar ngga merusak layout
                                        overflow: TextOverflow.ellipsis, // Kasih titik-titik (...) kalau kepanjangan
                                      ),
                                    ),
                                  ],


                                ] else ...[
                                  GestureDetector(
                                    onTap: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const MoodPage(),
                                        ),
                                      );
                                      _loadTodayMood();
                                    },
                                    child: const GlassCard(
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 30,
                                          horizontal: 20,
                                        ),
                                        child: Column(
                                          children: [
                                            Icon(
                                              Icons.add_reaction_outlined,
                                              size: 50,
                                              color: Colors.black54,
                                            ),
                                            SizedBox(height: 10),
                                            Text(
                                              "Catat Mood Hari Ini",
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          const SizedBox(height: 40),

                          // --- ACTION BUTTONS ---
                          Row(
                            children: [
                              Expanded(
                                child: _buildActionButton(
                                  context,
                                  "Riwayat",
                                  Icons.history,
                                  // Di dalam _buildActionButton "Riwayat"
                                  // Di dalam _buildActionButton "Riwayat"
                                  () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const MoodHistoryPage(),
                                      ),
                                    );

                                    // 🔥 HAPUS IF, LANGSUNG REFRESH SAJA
                                    // Ini menjamin UI selalu update walaupun user pakai tombol Back HP/Browser
                                    _loadTodayMood();
                                  },
                                  const Color(0xFF64B5F6), // Soft Blue Icon
                                ),
                              ),
                              const SizedBox(width: 15),
                              Expanded(
                                child: _buildActionButton(
                                  context,
                                  "Analisis",
                                  Icons.auto_awesome,
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const InsightPage(),
                                    ),
                                  ),
                                  const Color(0xFFBA68C8), // Soft Purple Icon
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 40),

                          // --- HABIT SECTION ---
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Habits Saya',
                                style: GoogleFonts.poppins(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              IconButton(
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.white,
                                ),
                                icon: const Icon(
                                  Icons.add,
                                  color: Colors.black87,
                                ),
                                onPressed: () async {
                                  final result = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const AddHabitPage(),
                                    ),
                                  );
                                  if (result == true) {
                                    _habitListKey.currentState?.loadHabits();
                                  }
                                },
                              ),
                            ],
                          ),

                          const SizedBox(height: 15),

                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.8),
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: DailyHabitList(key: _habitListKey),
                          ),

                          const SizedBox(height: 100),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: todayMood == null
          ? FloatingActionButton.extended(
              backgroundColor: const Color(0xFFFF6F61),
              elevation: 4,
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MoodPage()),
                );
                _loadTodayMood();
              },
              icon: const Icon(Icons.add, color: Colors.white),
              label: Text(
                "Mood",
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    String title,
    IconData icon,
    VoidCallback onTap,
    Color iconColor,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: iconColor, size: 24),
              const SizedBox(width: 10),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) return 'Selamat Pagi,';
    if (hour < 15) return 'Selamat Siang,';
    if (hour < 18) return 'Selamat Sore,';
    return 'Selamat Malam,';
  }
}

// --- WIDGET RIPPLE BACKGROUND (SOFT ANIMATION) ---
class AnimatedGradientBg extends StatefulWidget {
  final List<Color> colors;
  const AnimatedGradientBg({super.key, required this.colors});

  @override
  State<AnimatedGradientBg> createState() => _AnimatedGradientBgState();
}

class _AnimatedGradientBgState extends State<AnimatedGradientBg>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5), // Lebih lambat biar "Calm"
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.6,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: _scaleAnimation.value,
              colors: widget.colors,
              // Gradasi sangat halus (Pastel style)
              stops: const [0.2, 1.0],
            ),
          ),
        );
      },
    );
  }
}

// --- WIDGET GLASSMORPHISM ---
class GlassCard extends StatelessWidget {
  final Widget child;
  const GlassCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.55), // Lebih milky/susu dikit
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(
              0xFFFFDAB9,
            ).withOpacity(0.1), // Shadow peach tipis
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }
}

const Map<String, String> moodEmoji = {
  'overjoyed': '🤩',
  'happy': '😊',
  'okay': '😐',
  'stressed': '😵',
  'sad': '😭',
  'angry': '😡',
};

// 🔥 UPDATE PALETTE: ULTRA-SOFT PASTEL
final Map<String, List<Color>> moodGradients = {
  'overjoyed': [const Color(0xFFFFF9C4), const Color(0xFFFFF176)],
  'happy': [const Color(0xFFFFF3E0), const Color(0xFFFFCC80)],
  'okay': [const Color(0xFFE8F5E9), const Color(0xFFA5D6A7)],
  'stressed': [const Color(0xFFF3E5F5), const Color(0xFFCE93D8)],
  'sad': [const Color(0xFFE3F2FD), const Color(0xFF90CAF9)],
  'angry': [const Color(0xFFFFEBEE), const Color(0xFFEF9A9A)],
};
