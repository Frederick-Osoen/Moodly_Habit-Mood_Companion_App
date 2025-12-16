import 'package:flutter/material.dart';
import 'package:habit_mood_companion/utils/date_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DailyHabitList extends StatefulWidget {
  const DailyHabitList({super.key});

  @override
  State<DailyHabitList> createState() => DailyHabitListState();
}

class DailyHabitListState extends State<DailyHabitList> {
  bool _loading = true;
  List<Map<String, dynamic>> _habits = [];
  Set<String> _completedHabitIds = {};

  @override
  void initState() {
    super.initState();
    loadHabits();
  }

  Future<void> loadHabits() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final today = DateTime.now().toIso8601String().substring(0, 10);

      // Ambil habit
      final habitsResponse = await supabase
          .from('habits')
          .select()
          .eq('user_id', user.id)
          .order('created_at');

      // Ambil log harian
      final logsResponse = await supabase
          .from('habit_logs')
          .select('habit_id')
          .eq('user_id', user.id)
          .eq('date', today);

      if (mounted) {
        setState(() {
          _habits = List<Map<String, dynamic>>.from(habitsResponse);
          _completedHabitIds = List<Map<String, dynamic>>.from(logsResponse)
              .map((e) => e['habit_id'] as String)
              .toSet();
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // --- LOGIC HAPUS HABIT ---
  Future<void> _deleteHabit(String habitId) async {
    final supabase = Supabase.instance.client;
    try {
      await supabase.from('habits').delete().eq('id', habitId);
      
      // Hapus dari list lokal biar UI langsung update
      setState(() {
        _habits.removeWhere((h) => h['id'] == habitId);
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Habit berhasil dihapus')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus: $e')),
        );
      }
    }
  }
  

  // --- FITUR BARU: EDIT HABIT ---
  Future<void> _editHabit(String id, String currentTitle) async {
    final controller = TextEditingController(text: currentTitle);
    
    final newTitle = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah Nama Habit'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: "Nama baru..."),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (newTitle != null && newTitle.isNotEmpty && newTitle != currentTitle) {
      try {
        final supabase = Supabase.instance.client;
        await supabase
            .from('habits')
            .update({'title': newTitle})
            .eq('id', id);

        // Update list lokal biar UI langsung berubah
        setState(() {
          final index = _habits.indexWhere((h) => h['id'] == id);
          if (index != -1) {
            _habits[index]['title'] = newTitle;
          }
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Habit berhasil diupdate!')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal update: $e')),
          );
        }
      }
    }
  }

  Future<void> _toggleHabit(String habitId, bool currentValue) async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final today = DateTime.now().toIso8601String().substring(0, 10);

    // 1. Optimistic Update (Ubah tampilan UI duluan biar cepat)
    setState(() {
      if (currentValue) {
        _completedHabitIds.remove(habitId);
      } else {
        _completedHabitIds.add(habitId);
      }
    });

    try {
      if (!currentValue) {
        // 🔥 SOLUSI UTAMA: Pakai .upsert()
        // Artinya: "Simpan data ini. Kalau ternyata sudah ada, ya sudah update saja (jangan error)."
        // Ini membuatmu BEBAS mencentang berkali-kali.
        await supabase.from('habit_logs').upsert({
          'user_id': user.id,
          'habit_id': habitId,
          'date': today,
          'completed': true,
        }, onConflict: 'user_id, habit_id, date'); // Kunci agar tidak duplikat
      } else {
        // Hapus (Uncheck)
        await supabase.from('habit_logs').delete().match({
          'user_id': user.id,
          'habit_id': habitId,
          'date': today,
        });
      }
    } catch (e) {
      // 2. Kalau database gagal, kembalikan tampilan seperti semula
      setState(() {
        if (currentValue) {
          _completedHabitIds.add(habitId);
        } else {
          _completedHabitIds.remove(habitId);
        }
      });
      
      if (mounted) {
        // Tampilkan error (opsional, bisa dihapus kalau ingin silent)
        debugPrint('Error toggle habit: $e'); 
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  // Future<void> _toggleHabit(String habitId, bool currentValue) async {
  //   final supabase = Supabase.instance.client;
  //   final user = supabase.auth.currentUser;
  //   if (user == null) return;

  //   final today = DateTime.now().toIso8601String().substring(0, 10);

  //   // 1. Optimistic Update (Ubah tampilan dulu biar cepat)
  //   setState(() {
  //     if (currentValue) {
  //       _completedHabitIds.remove(habitId);
  //     } else {
  //       _completedHabitIds.add(habitId);
  //     }
  //   });

  //   try {
  //     if (!currentValue) {
  //       // Insert ke habit_logs
  //       await supabase.from('habit_logs').insert({
  //         'user_id': user.id,
  //         'habit_id': habitId,
  //         'date': today,
  //         'completed': true,
  //       });
  //     } else {
  //       // Hapus dari habit_logs
  //       await supabase.from('habit_logs').delete().match({
  //         'user_id': user.id,
  //         'habit_id': habitId,
  //         'date': todayDate(),
  //       });
  //     }
  //   } catch (e) {
  //     // 2. Kalau GAGAL, kembalikan tampilan seperti semula
  //     setState(() {
  //       if (currentValue) {
  //         _completedHabitIds.add(habitId);
  //       } else {
  //         _completedHabitIds.remove(habitId);
  //       }
  //     });
      
  //     // 🔥 TAMPILKAN ERROR BIAR KITA TAU PENYEBABNYA
  //     if (mounted) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text('Gagal: ${e.toString()}'),
  //           backgroundColor: Colors.red,
  //           duration: const Duration(seconds: 3),
  //         ),
  //       );
  //     }
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    
    if (_habits.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20.0),
        child: Center(
          child: Text(
            'Belum ada habit.\nYuk mulai bangun kebiasaan baik!',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _habits.length,
      itemBuilder: (context, index) {
        final habit = _habits[index];
        final id = habit['id'];
        final title = habit['title'];
        final isCompleted = _completedHabitIds.contains(id);

        // --- DISMISSIBLE WIDGET ---
        // Ini yang bikin bisa di-swipe
        return Dismissible(
          key: Key(id), // ID unik wajib ada
          direction: DismissDirection.endToStart, // Geser Kanan ke Kiri
          
          // Background saat digeser (Warna Merah + Icon Sampah)
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            color: Colors.redAccent,
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          
          // Konfirmasi sebelum hapus (UX Penting!)
          confirmDismiss: (direction) async {
            return await showDialog(
              context: context,
              builder: (BuildContext context) {
                return AlertDialog(
                  title: const Text("Hapus Habit?"),
                  content: Text("Yakin ingin menghapus '$title'? Riwayat habit ini juga akan hilang."),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text("Batal"),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text("Hapus", style: TextStyle(color: Colors.red)),
                    ),
                  ],
                );
              },
            );
          },
          
          // Aksi setelah dikonfirmasi & selesai swipe
          onDismissed: (direction) {
            _deleteHabit(id);
          },
          
          child: Card(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            // Bungkus dengan InkWell untuk menangkap Long Press
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onLongPress: () => _editHabit(id, title), // <--- PANGGIL DI SINI
              child: CheckboxListTile(
                title: Text(
                  title,
                  style: TextStyle(
                    decoration: isCompleted ? TextDecoration.lineThrough : null,
                    color: isCompleted ? Colors.grey : Colors.black87,
                    fontWeight: isCompleted ? FontWeight.normal : FontWeight.bold,
                  ),
                ),
                secondary: Icon(
                  isCompleted ? Icons.check_circle : Icons.circle_outlined,
                  color: isCompleted ? Colors.green : Colors.grey,
                ),
                value: isCompleted,
                activeColor: Colors.green,
                onChanged: (_) => _toggleHabit(id, isCompleted),
              ),
            ),
          ),
        );
      },
    );
  }
}