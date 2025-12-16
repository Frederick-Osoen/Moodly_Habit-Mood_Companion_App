import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../utils/date_helper.dart';

class MoodPage extends StatefulWidget {
  const MoodPage({super.key});

  @override
  State<MoodPage> createState() => _MoodPageState();
}

class _MoodPageState extends State<MoodPage> {
  String? selectedMood;
  final _noteController = TextEditingController();
  bool loading = false;

  // 🔥 GANTI EMAIL INI DENGAN EMAIL LOGIN KAMU
  static const adminEmail = 'admin@gmail.com';

  // Variable untuk Admin Time Travel
  DateTime _selectedDate = DateTime.now();

  // Cek apakah user saat ini adalah admin
  bool get _isAdmin {
    final user = Supabase.instance.client.auth.currentUser;
    return user?.email == adminEmail;
  }

  final moods = {
    'overjoyed': '🤩',
    'happy': '😊',
    'okay': '😐',
    'stressed': '😵',
    'sad': '😭',
    'angry': '😡',
  };

  // Fungsi Kalender untuk Admin
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> saveMood() async {
    if (selectedMood == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih mood dulu ya')),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user == null) throw Exception('User belum login');

      // 🔥 LOGIKA PENTING:
      // Kalau Admin: Pakai tanggal yang dipilih dari kalender.
      // Kalau User Biasa: Pakai tanggal hari ini (todayDate() dari helper).
      String dateString;
      if (_isAdmin) {
        dateString = DateFormat('yyyy-MM-dd').format(_selectedDate);
      } else {
        dateString = todayDate();
      }

      // 🔥 UPSERT: Simpan baru atau Update kalau tanggal itu sudah ada
      // Ini mencegah error "Constraint Violation"
      await supabase.from('moods').upsert({
        'user_id': user.id,
        'mood': selectedMood,
        'date': dateString,
        'note': _noteController.text.trim(),
      }, onConflict: 'user_id, date'); 

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isAdmin 
              ? 'Mood tanggal $dateString tersimpan!' 
              : 'Mood & Catatan tersimpan!'
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // String tanggal untuk display UI
    final displayDate = _isAdmin 
        ? DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_selectedDate)
        : 'Hari ini';

    return Scaffold(
      appBar: AppBar(title: const Text('Mood Entry')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- FITUR KHUSUS ADMIN ---
            if (_isAdmin) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange),
                ),
                child: Column(
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.admin_panel_settings, color: Colors.orange, size: 20),
                        SizedBox(width: 8),
                        Text(
                          "ADMIN MODE: TIME TRAVEL",
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Pilih tanggal masa lalu untuk mengisi data demo.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today, color: Colors.orange),
                      label: Text(
                        DateFormat('dd MMM yyyy').format(_selectedDate),
                        style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.orange),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            // ---------------------------

            Center(
              child: Text(
                _isAdmin 
                  ? 'Input mood untuk: $displayDate' 
                  : 'Gimana perasaan kamu hari ini?',
                style: const TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
            
            // Pilihan Mood
            Center(
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: moods.entries.map((entry) {
                  final isSelected = selectedMood == entry.key;
                  return ChoiceChip(
                    label: Text(
                      '${entry.value} ${entry.key}',
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: Colors.blue,
                    onSelected: (_) {
                      setState(() => selectedMood = entry.key);
                    },
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 30),

            // TextField Note
            TextField(
              controller: _noteController,
              decoration: InputDecoration(
                labelText: 'Ceritain dikit dong... (Opsional)',
                hintText: 'Kenapa kamu merasa begitu?',
                prefixIcon: const Icon(Icons.edit_note),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
              maxLines: 3,
            ),

            const SizedBox(height: 30),

            ElevatedButton(
              onPressed: loading ? null : saveMood,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: _isAdmin ? Colors.orange : null,
              ),
              child: loading
                  ? const SizedBox(
                      height: 20, 
                      width: 20, 
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)
                    )
                  : Text(_isAdmin ? 'Simpan (Mode Admin)' : 'Simpan Mood'),
            ),
          ],
        ),
      ),
    );
  }
}