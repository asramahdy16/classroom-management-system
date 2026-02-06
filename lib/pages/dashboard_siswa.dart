import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // Import Google Fonts
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class DashboardSiswaWidget extends StatefulWidget {
  const DashboardSiswaWidget({Key? key}) : super(key: key);
  

  @override
  State<DashboardSiswaWidget> createState() => _DashboardSiswaWidgetState();
}

class _DashboardSiswaWidgetState extends State<DashboardSiswaWidget> {
  String? nama;
  String? nisn;
  List<Map<String, String>> kelasSaya = [];
  bool isLoading = true;
  String? errorMessage;
  String? token;
  DateTime? lastBackPressed;


  @override
  void initState() {
    super.initState();
    _loadTokenAndFetch();
  }

  Future<void> _loadTokenAndFetch() async {
    final prefs = await SharedPreferences.getInstance();
    final storedToken = prefs.getString('token');
    if (storedToken == null) {
      Navigator.pushReplacementNamed(context, '/'); // Logout otomatis
      return;
    }
    setState(() {
      token = storedToken;
    });
    fetchProfileAndCourses();
  }

  Future<void> fetchProfileAndCourses() async {
    if (token == null) {
      setState(() {
        isLoading = false;
        errorMessage = "Sesi tidak valid. Silakan login kembali.";
      });
      return;
    }
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final headers = {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      };
      
      final profileUri = Uri.parse('https://supervisi.smplab-unp.sch.id/api/siswa/profile');
      final coursesUri = Uri.parse('https://supervisi.smplab-unp.sch.id/api/siswa/courses/');
      
      final profileResponse = await http.get(profileUri, headers: headers);
      final coursesResponse = await http.get(coursesUri, headers: headers);

      if (profileResponse.statusCode == 200 && coursesResponse.statusCode == 200) {
        final profileData = jsonDecode(profileResponse.body);
        final coursesData = jsonDecode(coursesResponse.body);

        setState(() {
          nama = profileData['data']['nama'];
          nisn = profileData['data']['nisn'];
          kelasSaya = (coursesData['data'] as List).map<Map<String, String>>((course) => {
            'pelajaran': (course['title'] ?? 'Tanpa Judul').toString(),
            'kelas': (course['kelas']?['nama'] ?? '-').toString(),
            'mapel': (course['mata_pelajaran']?['nama'] ?? '-').toString(),
            'guru': (course['guru']?['nama'] ?? 'N/A').toString(),
            'id': (course['id'] ?? '').toString(),
          }).toList();
        });
      } else {
        throw Exception('Gagal mengambil data. Status Profile: ${profileResponse.statusCode}, Status Courses: ${coursesResponse.statusCode}');
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Terjadi kesalahan: ${e.toString()}';
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _logout() async {
    setState(() => isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/');
  }


  void _launchWebsite() async {
    final Uri url = Uri.parse('https://supervisi.smplab-unp.sch.id/');
    if (!await launchUrl(
      url,
      mode: LaunchMode.externalApplication, // Gunakan aplikasi browser eksternal
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal membuka website')),
      );
    }
  }


@override
Widget build(BuildContext context) {
  return WillPopScope(
    onWillPop: _onWillPop,
    child: Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: _buildAppBar(),
      drawer: _buildDrawer(),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage != null
                ? _buildErrorState(errorMessage!)
                : _buildContent(),
      ),
    ),
  );
}



  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(
        'Dashboard',
        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.black87),
      ),
      backgroundColor: Colors.white,
      foregroundColor: Colors.black87,
      elevation: 0.5,
      actions: [
        IconButton(
          icon: const Icon(Icons.logout_outlined),
          tooltip: 'Log Out',
          onPressed: _logout,
        ),
      ],
    );
  }

  Future<bool> _onWillPop() {
  DateTime now = DateTime.now();
  if (lastBackPressed == null || now.difference(lastBackPressed!) > const Duration(seconds: 2)) {
    lastBackPressed = now;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Tekan sekali lagi untuk keluar'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
    return Future.value(false);
  }

  // Tutup aplikasi (bukan kembali ke login)
  Future.delayed(const Duration(milliseconds: 100), () {
    // Delay kecil agar tidak bentrok dengan SnackBar
    SystemNavigator.pop();
  });
  return Future.value(false); // Jangan lanjutkan pop normal
}


  
  Widget _buildDrawer() {
  return Drawer(
    child: ListView(
      padding: EdgeInsets.zero,
      children: [
        DrawerHeader(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF4A90E2), Color(0xFF50E3C2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.account_circle, size: 60, color: Colors.white),
              const SizedBox(height: 10),
              Text(
                nama ?? 'Nama Siswa',
                style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                nisn != null ? 'NISN: $nisn' : 'NISN Tidak Tersedia',
                style: GoogleFonts.outfit(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        ),

        // Tombol Dashboard
        ListTile(
          leading: const Icon(Icons.home_outlined),
          title: Text('Dashboard', style: GoogleFonts.outfit()),
          onTap: () => Navigator.pop(context),
        ),

        ListTile(
          leading: const Icon(Icons.public), // Ikon browser / globe
          title: Text('Akses Website', style: GoogleFonts.outfit()),
          onTap: _launchWebsite,
        ),

        ListTile(
          leading: const Icon(Icons.password_outlined), 
          title: Text('Ubah Password', style: GoogleFonts.outfit()),
          onTap: () {
            Navigator.pushNamed(context, '/ubah-password-siswa');
          },
        ),


        // Tambahan: Tombol Panduan Penggunaan
        ListTile(
          leading: const Icon(Icons.help_outline),
          title: Text('Panduan Penggunaan', style: GoogleFonts.outfit()),
          onTap: () {
            Navigator.pushNamed(context, '/panduan-siswa');
          },
        ),


        const Divider(),

        // Tombol Logout
        ListTile(
          leading: const Icon(Icons.logout_outlined),
          title: Text('Log Out', style: GoogleFonts.outfit()),
          onTap: _logout,
        ),
      ],
    ),
  );
}


  Widget _buildContent() {
    return RefreshIndicator(
      onRefresh: fetchProfileAndCourses,
      child: CustomScrollView(
        slivers: [
          // Header dengan Ilustrasi
          SliverToBoxAdapter(child: _buildHeaderCard()),
          
          // Judul "Mata Pelajaran"
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Text(
                'Mata Pelajaran Anda',
                style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
          ),

          // Grid untuk Kartu Pelajaran
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, // 2 kolom
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 0.85, // Rasio kartu agar sedikit lebih tinggi
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final course = kelasSaya[index];
                  return _buildCourseCard(
                    context,
                    pelajaran: course['pelajaran']!,
                    mapel: course['mapel']!,
                    guru: course['guru']!,
                    id: course['id']!,
                  );
                },
                childCount: kelasSaya.length,
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)), // Spasi di bawah
        ],
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A90E2), Color(0xFF50E3C2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selamat Datang,',
                  style: GoogleFonts.outfit(fontSize: 22, color: Colors.white.withOpacity(0.9)),
                ),
                Text(
                  nama ?? 'Siswa',
                  style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white, height: 1.2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Image.asset('assets/images/study_illustration.png', height: 90),
        ],
      ),
    );
  }

  // Fungsi untuk mendapatkan ikon dan warna berdasarkan nama pelajaran
  Map<String, dynamic> _getCourseVisuals(String pelajaran) {
    pelajaran = pelajaran.toLowerCase();
    // mapel = mapel.toLowerCase();
    if (pelajaran.contains('matematika')|| pelajaran.contains('mtk')) {
      return {'icon': Icons.calculate_outlined, 'color': Colors.orange.shade100, 'iconColor': Colors.orange.shade800};
    }
    if (pelajaran.contains('bahasa indonesia')) {
      return {'icon': Icons.translate_outlined, 'color': Colors.blue.shade100, 'iconColor': Colors.blue.shade800};
    }
    if (pelajaran.contains('bahasa inggris')) {
      return {'icon': Icons.translate_outlined, 'color': Colors.red.shade100, 'iconColor': Colors.red.shade800};
    }
    if (pelajaran.contains('ipa') || pelajaran.contains('fisika') || pelajaran.contains('biologi')) {
      return {'icon': Icons.science_outlined, 'color': Colors.green.shade100, 'iconColor': Colors.green.shade800};
    }
    if (pelajaran.contains('pkn')) {
      return {'icon': Icons.public_outlined, 'color': Colors.purple.shade100, 'iconColor': Colors.purple.shade800};
    }
    if (pelajaran.contains('ips')) {
      return {'icon': Icons.public_outlined, 'color': Colors.yellow.shade100, 'iconColor': Colors.yellow.shade800};
    }
    if (pelajaran.contains('informatika') || pelajaran.contains('tik')) {
      return {'icon': Icons.computer_outlined, 'color': Colors.blue.shade100, 'iconColor': Colors.blue.shade800};
    }
    if (pelajaran.contains('penjas') || pelajaran.contains('penjasorkes') || pelajaran.contains('pjok')) {
      return { 'icon': Icons.sports_basketball_outlined, 'color': Colors.orange.shade100, 'iconColor': Colors.orange.shade800};
    }
    return {'icon': Icons.menu_book_outlined, 'color': Colors.grey.shade200, 'iconColor': Colors.grey.shade800};
  }

  Widget _buildCourseCard(BuildContext context, {required String pelajaran, required String mapel, required String guru, required String id}) {
    final visuals = _getCourseVisuals(mapel);

    return Card(
      elevation: 2.5,
      shadowColor: Colors.grey.withOpacity(0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          // Navigator.pushNamed(context, '/df-pertemuan-siswa', arguments: {'id': id, 'token': token});
          Navigator.pushNamed(context, '/df-pertemuan-siswa', arguments: {'id': id});

        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: visuals['color'],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(visuals['icon'], color: visuals['iconColor']),
              ),
              const SizedBox(height: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pelajaran,
                    style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    guru,
                    style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey[600]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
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
            Text(
              'Gagal Memuat Data',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(color: Colors.black87, fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(color: Colors.grey[600], fontSize: 16),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: fetchProfileAndCourses,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: const Color(0xFF4A90E2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
            )
          ],
        ),
      ),
    );
  }
}