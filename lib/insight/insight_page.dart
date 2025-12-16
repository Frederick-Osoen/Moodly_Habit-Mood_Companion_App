import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

class InsightPage extends StatefulWidget {
  const InsightPage({super.key});

  @override
  State<InsightPage> createState() => _InsightPageState();
}

class _InsightPageState extends State<InsightPage> {
  bool _loading = true;
  
  // Hasil Analisis
  String _topHabit = '-';
  int _topHabitCount = 0;
  double _avgMoodScore = 0.0;
  int _happyDaysCount = 0;

  // Skor untuk konversi mood ke angka
  final Map<String, int> _moodScoreMap = {
    'angry': 1,
    'sad': 2,
    'stressed': 3,
    'okay': 4,
    'happy': 5,
    'overjoyed': 6,
  };

  @override
  void initState() {
    super.initState();
    _analyzeData();
  }

  Future<void> _analyzeData() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      if (user == null) return;

      // 1. Ambil data Moods (30 hari terakhir)
      final moodsResponse = await supabase
          .from('moods')
          .select('mood, date')
          .eq('user_id', user.id)
          .gte('date', DateTime.now().subtract(const Duration(days: 30)).toIso8601String());

      // 2. Ambil data Habit Logs (30 hari terakhir)
      final habitsResponse = await supabase
          .from('habit_logs')
          .select('habit_id, habits(title)')
          .eq('user_id', user.id)
          .gte('date', DateTime.now().subtract(const Duration(days: 30)).toIso8601String());

      if (!mounted) return;

      // --- PROSES ANALISIS ---
      
      // A. Rata-rata Mood & Hari Happy
      if (moodsResponse.isNotEmpty) {
        double totalScore = 0;
        int happyCount = 0;
        for (var m in moodsResponse) {
          String mood = m['mood'];
          totalScore += (_moodScoreMap[mood] ?? 3);
          if (mood == 'happy' || mood == 'overjoyed') {
            happyCount++;
          }
        }
        _avgMoodScore = totalScore / moodsResponse.length;
        _happyDaysCount = happyCount;
      }

      // B. Habit Paling Rajin
      if (habitsResponse.isNotEmpty) {
        Map<String, int> habitCounts = {};
        for (var h in habitsResponse) {
          // habitsResponse berisi: {habit_id: "...", habits: {title: "..."}}
          final habitData = h['habits'];
          // Handle jika habitData null atau struktur berbeda
          String title = (habitData != null && habitData is Map) ? habitData['title'] : 'Unknown';
          
          habitCounts[title] = (habitCounts[title] ?? 0) + 1;
        }

        // Cari yang terbanyak
        var sortedHabits = habitCounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        
        if (sortedHabits.isNotEmpty) {
          _topHabit = sortedHabits.first.key;
          _topHabitCount = sortedHabits.first.value;
        }
      }

      setState(() {
        _loading = false;
      });

    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          'Analisis 30 Hari Terakhir',
          style: GoogleFonts.poppins(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Stack(
        children: [
          // 1. Background Gradient (Senada dengan History)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFE3F2FD), // Soft Blue
                  Color(0xFFF3E5F5), // Soft Purple
                ],
              ),
            ),
          ),

          // 2. Content
          SafeArea(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Performa Kamu",
                          style: GoogleFonts.poppins(fontSize: 18, color: Colors.black54),
                        ),
                        const SizedBox(height: 20),
                        
                        // GRID MENU: 2 Kolom
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 15,
                          mainAxisSpacing: 15,
                          childAspectRatio: 3, // Kartu agak tinggi
                          children: [
                            // KARTU 1: Rata-rata Mood
                            _buildGlassCard(
                              title: "Skor Mood",
                              value: _avgMoodScore.toStringAsFixed(1),
                              subtitle: "/ 6.0",
                              icon: Icons.speed,
                              color: const Color(0xFF64B5F6), // Blue
                              footer: _getMoodDescription(_avgMoodScore),
                            ),

                            // KARTU 2: Hari Bahagia
                            _buildGlassCard(
                              title: "Hari Happy",
                              value: "$_happyDaysCount",
                              subtitle: "hari",
                              icon: Icons.sentiment_very_satisfied,
                              color: const Color(0xFFFFB74D), // Orange
                              footer: "Pertahankan!",
                            ),

                            // KARTU 3: Habit Terbaik (Lebar 2 kolom nanti di bawah)
                            // Disini kita taruh info lain dulu atau biarkan 2 grid
                          ],
                        ),

                        const SizedBox(height: 5),

                        // KARTU BESAR: Top Habit (Full Width)
                        _buildWideGlassCard(
                          title: "Habit Paling Rajin",
                          value: _topHabit,
                          count: "$_topHabitCount kali",
                          icon: Icons.emoji_events,
                          color: const Color(0xFFFFD54F), // Gold
                        ),

                        const SizedBox(height: 15),

                        // KARTU MOTIVASI (Full Width)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.lightbulb, color: Colors.amber, size: 30),
                              const SizedBox(width: 15),
                              Expanded(
                                child: Text(
                                  _getMotivationText(),
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: Colors.black87,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET HELPER ---

  Widget _buildGlassCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required String footer,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.6),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.9)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(0.15),
            child: Icon(icon, color: color),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    value,
                    style: GoogleFonts.poppins(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
          Text(
            footer,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWideGlassCard({
    required String title,
    required String value,
    required String count,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white.withOpacity(0.7), Colors.white.withOpacity(0.5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  "Dilakukan $count bulan ini",
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getMoodDescription(double score) {
    if (score >= 5) return "Luar Biasa!";
    if (score >= 4) return "Cukup Baik";
    if (score >= 3) return "Sedikit Stress";
    return "Butuh Healing";
  }

  String _getMotivationText() {
    if (_avgMoodScore >= 4.5) return "Energi positifmu menular! Terus sebarkan kebahagiaan.";
    if (_avgMoodScore >= 3.0) return "Hari yang seimbang. Jangan lupa istirahat yang cukup ya.";
    return "Tidak apa-apa merasa lelah. Ambil waktu sejenak untuk dirimu sendiri.";
  }
}