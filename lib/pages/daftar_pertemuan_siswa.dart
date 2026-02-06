import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // Import Google Fonts
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class DaftarPertemuanSiswaWidget extends StatefulWidget {
  const DaftarPertemuanSiswaWidget({super.key});

  @override
  State<DaftarPertemuanSiswaWidget> createState() =>
      _DaftarPertemuanSiswaWidgetState();
}

String formatTanggalEvaluasi(String input) {
  try {
    final parsed = DateTime.parse(input);
    final formatterTanggal = DateFormat("d MMMM y", "id_ID");
    final formatterWaktu = DateFormat("HH:mm");
    return "${formatterTanggal.format(parsed)} pukul ${formatterWaktu.format(parsed)}";
  } catch (e) {
    return input; // fallback jika format tidak valid
  }
}

class _DaftarPertemuanSiswaWidgetState
    extends State<DaftarPertemuanSiswaWidget> {
  List<Map<String, dynamic>> daftarPertemuan = [];
  bool isLoading = true;
  String? errorMessage;
  String? token;
  String? idKelas;
  String courseTitle = "Daftar Pertemuan";

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadTokenAndId();
  }

  Future<void> _loadTokenAndId() async {
    final prefs = await SharedPreferences.getInstance();
    final storedToken = prefs.getString('token');
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    if (token == null || idKelas == null) {
      idKelas = args?['id']?.toString();
      token = storedToken;

      if (idKelas != null && token != null) {
        fetchPertemuan();
      } else {
        setState(() {
          isLoading = false;
          errorMessage = "ID kelas atau token tidak valid.";
        });
      }
    }
  }



  Future<void> fetchPertemuan() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await http.get(
        Uri.parse(
            'https://supervisi.smplab-unp.sch.id/api/siswa/courses/$idKelas/pertemuan'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json'
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            daftarPertemuan = List<Map<String, dynamic>>.from(data['data']);
            if (daftarPertemuan.isNotEmpty) {
              courseTitle = daftarPertemuan.first['course']?['title'] ??
                  'Daftar Pertemuan';
            }
          });
        }
      } else {
        throw Exception(
            'Gagal mengambil data pertemuan (Status: ${response.statusCode})');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          errorMessage = 'Terjadi kesalahan: ${e.toString()}';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> submitEvaluasi(String idPertemuan, String indikator) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => const Dialog(
        child: Padding(
          padding: EdgeInsets.all(20.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Text("Mengirim..."),
            ],
          ),
        ),
      ),
    );

    // Ambil token dari SharedPreferences secara langsung
    final prefs = await SharedPreferences.getInstance();
    final currentToken = prefs.getString('token');

    if (currentToken == null) {
      if (mounted) Navigator.of(context).pop(); // Tutup loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Sesi login Anda telah habis. Silakan login ulang."),
          backgroundColor: Colors.red.shade600,
        ),
      );
      return;
    }

    Future<http.Response> sendRequest() {
      return http.post(
        Uri.parse('https://supervisi.smplab-unp.sch.id/api/siswa/evaluasi'),
        headers: {
          'Authorization': 'Bearer $currentToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'id_pertemuan': idPertemuan,
          'indikator': indikator,
        }),
      );
    }

    try {
      http.Response response = await sendRequest();

      if (response.statusCode == 302) {
        throw Exception('Sesi login Anda telah habis. Silakan login ulang.');
      }

      if (response.statusCode != 200) {
        await Future.delayed(const Duration(seconds: 1));
        response = await sendRequest();
      }

      if (mounted) Navigator.of(context).pop(); // Close loading dialog
      if (mounted) Navigator.of(context).pop(); // Close modal

      if (response.statusCode == 200) {
        await fetchPertemuan();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Evaluasi berhasil dikirim'),
              backgroundColor: Colors.green.shade600,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              margin: const EdgeInsets.all(16),
            ),
          );
        }
      } else {
        throw Exception('Gagal mengirim evaluasi (Status: ${response.statusCode})');
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop(); // Close loading dialog
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  void _showPertemuanModal(Map<String, dynamic> pertemuan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
      ),
      builder: (context) => _PertemuanDetailSheet(pertemuan: pertemuan),
    );
  }

  void _showEvaluasiModal(String idPertemuan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
      ),
      builder: (BuildContext context) => _EvaluasiSheet(
        onSubmit: (selectedValue) {
          submitEvaluasi(idPertemuan, selectedValue);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: _buildAppBar(),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage != null
                ? _buildErrorState(errorMessage!)
                : _buildContent(),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(courseTitle, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.black87)),
      backgroundColor: Colors.white,
      elevation: 0.5,
      foregroundColor: Colors.black87,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new),
        onPressed: () => Navigator.pop(context),
      ),
    );
  }

  Widget _buildContent() {
    return RefreshIndicator(
      onRefresh: fetchPertemuan,
      child: daftarPertemuan.isEmpty
          ? Center(
              child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.event_busy_outlined, size: 80, color: Colors.grey[300]),
                const SizedBox(height: 16),
                Text('Belum ada pertemuan',
                    style: GoogleFonts.outfit(color: Colors.grey[600], fontSize: 18)),
              ],
            ))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              itemCount: daftarPertemuan.length,
              itemBuilder: (context, index) {
                final pertemuan = daftarPertemuan[index];
                return _buildPertemuanCard(pertemuan);
              },
            ),
    );
  }

  Widget _buildPertemuanCard(Map<String, dynamic> pertemuan) {
    final bool sudahEvaluasi = pertemuan['sudah_evaluasi'] == true;
    return Card(
      elevation: 3,
      shadowColor: Colors.grey.withOpacity(0.15),
      margin: const EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pertemuan['nama_pertemuan'] ?? 'Tanpa Nama',
                style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.calendar_today_outlined, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 8),
                Text(pertemuan['tanggal_pertemuan'] ?? '-',
                    style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey[700])),
              ],
            ),
            const Divider(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.visibility_outlined, size: 20),
                  label: const Text('Detail'),
                  onPressed: () => _showPertemuanModal(pertemuan),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.blue.shade700,
                    textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  icon: Icon(sudahEvaluasi ? Icons.check_circle_outline : Icons.rate_review_outlined, size: 20),
                  label: Text(sudahEvaluasi ? 'Dievaluasi' : 'Evaluasi'),
                  onPressed: sudahEvaluasi ? null : () => _showEvaluasiModal(pertemuan['id_pertemuan'].toString()),
                  style: ElevatedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.green.shade600,
                    disabledBackgroundColor: Colors.grey.shade300,
                    disabledForegroundColor: Colors.grey.shade500,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                    textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off, color: Colors.grey[400], size: 80),
            const SizedBox(height: 20),
            Text('Gagal Memuat Data',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(color: Colors.black87, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(message,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(color: Colors.grey[600], fontSize: 16)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: fetchPertemuan,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.blue.shade600,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
            )
          ],
        ),
      ),
    );
  }
}

// ## MODAL SHEET DETAIL DENGAN GAYA MODERN ##
class _PertemuanDetailSheet extends StatefulWidget {
  final Map<String, dynamic> pertemuan;
  const _PertemuanDetailSheet({required this.pertemuan});

  @override
  State<_PertemuanDetailSheet> createState() => _PertemuanDetailSheetState();
}

class _PertemuanDetailSheetState extends State<_PertemuanDetailSheet> {
  final ScrollController _scrollController = ScrollController();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is OverscrollNotification &&
              notification.overscroll < 0 &&
              _scrollController.offset <= 0) {
            // Jika sudah di atas dan user scroll ke atas -> tutup sheet
            Navigator.of(context).pop();
            return true;
          }
          return false;
        },
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text('Detail Pertemuan',
                  style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              _buildDetailField('Nama Pertemuan', widget.pertemuan['nama_pertemuan']),
              _buildDetailField('Topik', widget.pertemuan['topik']),
              _buildDetailField('Capaian Pembelajaran', widget.pertemuan['capaian_pembelajaran']),
              _buildDetailField('Indikator', widget.pertemuan['indikator']),
              _buildDetailField('Tanggal Pertemuan', widget.pertemuan['tanggal_pertemuan']),
              // _buildDetailField('Refleksi Guru',
              //     widget.pertemuan['refleksi'] ?? 'Belum ada refleksi dari guru.'),
              if (widget.pertemuan.containsKey('evaluasi') && widget.pertemuan['evaluasi'] != null)
              ...[
                const SizedBox(height: 16),
                Divider(thickness: 1.5, color: Colors.grey[300]),
                const SizedBox(height: 24),
                Text('Evaluasi Anda',
                    style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                _buildDetailField('Indikator Penilaian', widget.pertemuan['evaluasi']['indikator_label']),
                _buildDetailField(
                  'Tanggal Pengisian',
                  formatTanggalEvaluasi(widget.pertemuan['evaluasi']['tanggal_evaluasi']),
                ),

              ],

            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailField(String title, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: GoogleFonts.outfit(
                  color: Colors.grey[600], fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(value ?? '-',
              style: GoogleFonts.outfit(color: Colors.black87, fontSize: 16, height: 1.4)),
        ],
      ),
    );
  }
}




// ## MODAL SHEET EVALUASI DENGAN GAYA MODERN ##
class _EvaluasiSheet extends StatefulWidget {
  final Function(String) onSubmit;
  const _EvaluasiSheet({required this.onSubmit});

  @override
  State<_EvaluasiSheet> createState() => __EvaluasiSheetState();
}

class __EvaluasiSheetState extends State<_EvaluasiSheet> {
  String? _selectedValue;
  final List<String> _options = [
    'Sangat Paham',
    'Paham',
    'Paham Tapi Kurang Mengerti',
    'Tidak Paham',
    'Sangat Tidak Paham'
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      padding: MediaQuery.of(context).viewInsets,
      duration: const Duration(milliseconds: 200),
      curve: Curves.decelerate,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
                child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(10)))),
            const SizedBox(height: 24),
            Text('Evaluasi Pembelajaran',
                style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Bagaimana pemahamanmu tentang materi hari ini?',
                style: GoogleFonts.outfit(color: Colors.grey[700], fontSize: 15)),
            const SizedBox(height: 16),
            ..._options.map((option) {
              return RadioListTile<String>(
                title: Text(option, style: GoogleFonts.outfit()),
                value: option,
                groupValue: _selectedValue,
                onChanged: (value) => setState(() => _selectedValue = value),
                activeColor: Colors.blue.shade600,
                contentPadding: EdgeInsets.zero,
              );
            }).toList(),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _selectedValue == null ? null : () => widget.onSubmit(_selectedValue!),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  textStyle: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                child: const Text('Kirim Evaluasi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}