import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class MoodHistoryPage extends StatefulWidget {
  const MoodHistoryPage({super.key});

  @override
  State<MoodHistoryPage> createState() => _MoodHistoryPageState();
}

class _MoodHistoryPageState extends State<MoodHistoryPage> {
  bool loading = true;
  List<Map<String, dynamic>> moods = [];

  // --- CHART LOGIC ---
  List<FlSpot> _buildChartSpots() {
    final List<FlSpot> spots = [];
    for (int i = 0; i < moods.length; i++) {
      final mood = moods[i]['mood'];
      final score = moodScore[mood] ?? 3;
      spots.add(FlSpot(i.toDouble(), score.toDouble()));
    }
    return spots;
  }

  // --- MOST FREQUENT MOOD LOGIC ---
  MapEntry<String, int>? getMostFrequentMood() {
    if (moods.isEmpty) return null;
    final Map<String, int> counter = {};
    for (final item in moods) {
      final mood = item['mood'];
      counter[mood] = (counter[mood] ?? 0) + 1;
    }
    counter.removeWhere((key, value) => key == null);
    final sorted = counter.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first;
  }

  // --- DATE LABEL HELPER ---
  String _getDateLabel(int index) {
    if (index < 0 || index >= moods.length) return '';
    final date = DateTime.parse('${moods[index]['date']}T00:00:00');
    return DateFormat('dd/MM').format(date);
  }

  // Data Mood & Score
  final Map<String, int> moodScore = {
    'angry': 1, 'sad': 2, 'stressed': 3,
    'okay': 4, 'happy': 5, 'overjoyed': 6,
  };

  final Map<String, String> emojiMap = {
    'overjoyed': '🤩', 'happy': '😊', 'okay': '😐',
    'stressed': '😵', 'sad': '😭', 'angry': '😡',
  };

  // Warna indikator (Pastel)
  final Map<String, Color> moodColors = {
    'angry': const Color(0xFFEF9A9A),    // Soft Red
    'sad': const Color(0xFF90CAF9),      // Soft Blue
    'stressed': const Color(0xFFCE93D8), // Soft Purple
    'okay': const Color(0xFFA5D6A7),     // Soft Green
    'happy': const Color(0xFFFFCC80),    // Soft Orange
    'overjoyed': const Color(0xFFFFF59D),// Soft Yellow
  };

  @override
  void initState() {
    super.initState();
    _loadMoodHistory();
  }

  Future<void> _loadMoodHistory() async {
    setState(() => loading = true);

    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final response = await supabase
          .from('moods')
          .select('id, mood, date, note') // 1. 🔥 SELECT kolom 'note' juga
          .eq('user_id', user.id)
          .order('date', ascending: true);

      if (mounted) {
        setState(() {
          moods = List<Map<String, dynamic>>.from(response);
          loading = false;
        });
      }
    } on PostgrestException catch (e) {
      if (mounted) {
        setState(() => loading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Database error: ${e.message}')));
      }
    }
  }

  // --- LOGIKA UPDATE (EDIT MOOD & NOTE) ---
  // 2. 🔥 Update fungsi ini menerima parameter 'newNote'
  Future<void> _updateMood(String id, String newMood, String newNote) async {
    debugPrint('🔥 UPDATE DIPANGGIL id=$id mood=$newMood note=$newNote');

    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) return;

    // Update kedua kolom: mood dan note
    await supabase.from('moods').update({
      'mood': newMood,
      'note': newNote, 
    }).eq('id', id);

    await _loadMoodHistory(); // Reload data agar tampilan update

    if (mounted) {
      Navigator.pop(context); // Tutup dialog
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mood & Catatan berhasil diperbarui!')),
      );
    }
  }

  // --- LOGIKA DELETE (HAPUS) ---
  Future<void> _deleteMood(String id) async {
    debugPrint('🔥 DELETE DIPANGGIL id=$id');

    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) return;

    await supabase.from('moods').delete().eq('id', id);

    await _loadMoodHistory(); // Reload data setelah hapus

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mood berhasil dihapus!'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // --- TAMPILKAN POPUP OPSI ---
  void _showActionModal(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle garis kecil di atas sheet
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 20),
              Text(
                "Atur Mood",
                style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              // Tombol Edit
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.blue),
                title: Text("Ubah / Edit", style: GoogleFonts.poppins()),
                onTap: () {
                  Navigator.pop(context); // Tutup modal bawah
                  _showEditDialog(item); // Buka dialog edit
                },
              ),

              // Tombol Hapus
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: Text("Hapus Data", style: GoogleFonts.poppins(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context); // Tutup modal bawah
                  _showDeleteConfirm(item['id'].toString()); // Buka konfirmasi hapus
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // --- TAMPILKAN DIALOG EDIT (MOOD + NOTE) ---
  void _showEditDialog(Map<String, dynamic> item) {
    String selectedMood = item['mood'];
    // 3. 🔥 Buat controller, isi dengan note yang sudah ada (kalau null diisi string kosong)
    final noteController = TextEditingController(text: item['note'] ?? '');

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                "Edit Mood & Catatan",
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              // Gunakan SingleChildScrollView agar tidak overflow kalau keyboard muncul
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Pilih Mood:", style: GoogleFonts.poppins(fontSize: 14)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: emojiMap.entries.map((entry) {
                        final isSelected = selectedMood == entry.key;
                        return ChoiceChip(
                          label: Text("${entry.value} ${entry.key}"),
                          selected: isSelected,
                          selectedColor: moodColors[entry.key],
                          onSelected: (val) {
                            setDialogState(() => selectedMood = entry.key);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    // 4. 🔥 Input TextField untuk Edit Note
                    TextField(
                      controller: noteController,
                      decoration: const InputDecoration(
                        labelText: 'Catatan',
                        border: OutlineInputBorder(),
                        hintText: 'Tulis sesuatu...',
                      ),
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Batal"),
                ),
                ElevatedButton(
                  onPressed: () => _updateMood(
                    item['id'].toString(), 
                    selectedMood,
                    noteController.text.trim() // Kirim nilai note baru
                  ),
                  child: const Text("Simpan"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- TAMPILKAN KONFIRMASI HAPUS ---
  void _showDeleteConfirm(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Hapus Mood?"),
        content: const Text("Data ini akan hilang permanen."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteMood(id);
            },
            child: const Text("Hapus", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Balik urutan untuk List (Terbaru di atas)
    final reversedMoods = List.from(moods.reversed);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          'Riwayat Perasaan',
          style: GoogleFonts.poppins(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // PENTING: Kembali dengan nilai 'true' agar Home Page tau harus refresh
            Navigator.pop(context, true);
          },
        ),
      ),
      body: Stack(
        children: [
          // Background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFF3E0), Color(0xFFE3F2FD)],
              ),
            ),
          ),
          SafeArea(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : moods.isEmpty
                ? Center(
                    child: Text(
                      'Belum ada data.',
                      style: GoogleFonts.poppins(),
                    ),
                  )
                : Column(
                    children: [
                      // ===============================
                      // INSIGHT: MOOD PALING SERING
                      // ===============================
                      if (getMostFrequentMood() != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Container(
                            // ... Decoration logic (sama)
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.6),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  emojiMap[getMostFrequentMood()!.key] ?? '🙂',
                                  style: const TextStyle(fontSize: 24),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Mood paling sering: '
                                  '${getMostFrequentMood()!.key.toUpperCase()} '
                                  '(${getMostFrequentMood()!.value}x)',
                                  style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // ===============================
                      // CHART (Logic Grafik Sama)
                      // ===============================
                      Container(
                        height: 200,
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: LineChart(
                          LineChartData(
                            minX: 0,
                            maxX: moods.isNotEmpty ? (moods.length - 1).toDouble() : 0,
                            minY: 1, maxY: 6,
                            gridData: const FlGridData(show: false),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  interval: 1,
                                  getTitlesWidget: (value, meta) {
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Text(
                                        _getDateLabel(value.toInt()),
                                        style: GoogleFonts.poppins(fontSize: 10),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            ),
                            lineBarsData: [
                              LineChartBarData(
                                spots: _buildChartSpots(),
                                isCurved: true,
                                color: const Color(0xFFFF6F61),
                                barWidth: 3,
                                dotData: const FlDotData(show: true),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // ===============================
                      // LIST MOOD
                      // ===============================
                      Expanded(
                        child: ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: reversedMoods.length,
                          itemBuilder: (context, index) {
                            final item = reversedMoods[index];
                            final date = DateTime.parse('${item['date']}T00:00:00');
                            final formattedDate = DateFormat('EEEE, d MMM yyyy', 'id_ID').format(date);
                            final note = item['note']; // Ambil note

                            return InkWell(
                              onTap: () => _showActionModal(item),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.7),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8),
                                  ],
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  leading: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: (moodColors[item['mood']] ?? Colors.grey).withOpacity(0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      emojiMap[item['mood']] ?? '❓',
                                      style: const TextStyle(fontSize: 28),
                                    ),
                                  ),
                                  title: Text(
                                    item['mood'].toString().toUpperCase(),
                                    style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                                  ),
                                  // 5. 🔥 Tampilkan Catatan di Subtitle
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(formattedDate, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[700])),
                                      
                                      // Jika ada catatan, tampilkan dengan style italic
                                      if (note != null && note.toString().isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          '"$note"',
                                          style: GoogleFonts.poppins(
                                            fontSize: 13,
                                            fontStyle: FontStyle.italic,
                                            color: Colors.black87
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ]
                                    ],
                                  ),
                                  trailing: const Icon(Icons.more_vert, color: Colors.grey),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}