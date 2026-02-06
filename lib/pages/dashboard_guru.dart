import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';


class DashboardGuruWidget extends StatefulWidget {
  const DashboardGuruWidget({Key? key}) : super(key: key);

  @override
  State<DashboardGuruWidget> createState() => _DashboardGuruWidgetState();
}

class _DashboardGuruWidgetState extends State<DashboardGuruWidget> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  String namaGuru = 'Nama Guru';
  String nikGuru = 'NIK Guru';
  List<Map<String, String>> kelasSaya = [];
  bool isLoading = true;
  String? errorMessage;
  String? token;
  DateTime? lastBackPressed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newArguments = ModalRoute.of(context)?.settings.arguments;
    if (newArguments != null && newArguments is String) {
      token = newArguments;
      _fetchData();
    }
  }

  Future<void> _fetchData() async {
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

      final profileFuture = http.get(Uri.parse('https://supervisi.smplab-unp.sch.id/api/guru/profile'), headers: headers);
      final coursesFuture = http.get(Uri.parse('https://supervisi.smplab-unp.sch.id/api/guru/courses'), headers: headers);

      final responses = await Future.wait([profileFuture, coursesFuture]);
      final profileResponse = responses[0];
      final coursesResponse = responses[1];

      if (profileResponse.statusCode == 200) {
        final profileData = jsonDecode(profileResponse.body)['data'];
        namaGuru = profileData['nama'] ?? 'Nama Guru';
        nikGuru = profileData['nik'] ?? 'NIK Tidak tersedia';
      } else {
        throw Exception('Gagal mengambil profil (Status: ${profileResponse.statusCode})');
      }

      if (coursesResponse.statusCode == 200) {
        final coursesData = jsonDecode(coursesResponse.body)['data'] as List;
        kelasSaya = coursesData.map<Map<String, String>>((course) {
          return {
            'id': course['id'].toString(),
            'pelajaran': '${course['mata_pelajaran']['nama'] ?? ''} | ${course['title'] ?? ''}',
            'kelas': 'Kelas ${course['kelas']['nama'] ?? ''}',
            'jumlahSiswa': '${(course['siswa'] as List).length} Siswa',
          };
        }).toList();
      } else {
        throw Exception('Gagal mengambil data kelas (Status: ${coursesResponse.statusCode})');
      }
    } catch (e) {
      errorMessage = 'Terjadi kesalahan: ${e.toString()}';
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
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



  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (mounted) Navigator.pushReplacementNamed(context, '/');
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
    SystemNavigator.pop();
    return Future.value(true);
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        key: scaffoldKey,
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
      title: Text('Dashboard Guru', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.black87)),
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

  Widget _buildDrawer() {
  return Drawer(
    child: ListView(
      padding: EdgeInsets.zero,
      children: [
        DrawerHeader(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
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
                namaGuru,
                style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                'NIK: $nikGuru',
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
            Navigator.pushNamed(context, '/ubah-password-guru');
          },
        ),


        // Tambahan: Tombol Panduan Penggunaan
        ListTile(
          leading: const Icon(Icons.help_outline),
          title: Text('Panduan Penggunaan', style: GoogleFonts.outfit()),
          onTap: () {
            Navigator.pushNamed(context, '/panduan-guru');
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
      onRefresh: _fetchData,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHeaderCard()),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Text(
                'Kelas yang Anda Ajar',
                style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          kelasSaya.isEmpty
              ? _buildEmptyState()
              : _buildCoursesGrid(),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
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
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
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
                  'Halo, Pengajar!',
                  style: GoogleFonts.outfit(fontSize: 22, color: Colors.white.withOpacity(0.9)),
                ),
                Text(
                  namaGuru,
                  style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white, height: 1.2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Image.asset('assets/images/teacher_illustration.png', height: 90),
          Image.asset('assets/images/study_illustration.png', height: 90),
          // Image.asset('assets/images/logo.png', height: 90),
        ],
      ),
    );
  }

  Map<String, dynamic> _getCourseVisuals(String pelajaran) {
    pelajaran = pelajaran.toLowerCase();
    if (pelajaran.contains('matematika')) {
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

  Widget _buildCoursesGrid() {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 0.85,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final course = kelasSaya[index];
            return _buildCourseCard(context, course: course);
          },
          childCount: kelasSaya.length,
        ),
      ),
    );
  }

  Widget _buildCourseCard(BuildContext context, {required Map<String, String> course}) {
    final visuals = _getCourseVisuals(course['pelajaran']!);

    return Card(
      elevation: 2.5,
      shadowColor: Colors.grey.withOpacity(0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          Navigator.pushNamed(context, '/df-pertemuan', arguments: {'token': token, 'courseId': course['id']});
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: visuals['color'],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(visuals['icon'], color: visuals['iconColor']),
              ),
              const Spacer(),
              Text(
                course['pelajaran']!,
                style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                course['kelas']!,
                style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey[600]),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.groups_outlined, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    course['jumlahSiswa']!,
                    style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey[800], fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildEmptyState() {
    return SliverFillRemaining(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.school_outlined, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'Anda belum memiliki kelas',
              style: GoogleFonts.outfit(color: Colors.grey[600], fontSize: 18),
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
              onPressed: _fetchData,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: const Color(0xFF6366F1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
            )
          ],
        ),
      ),
    );
  }
}