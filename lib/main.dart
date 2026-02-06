import 'package:classroom_management/pages/daftar_pertemuan_guru.dart';
import 'package:flutter/material.dart';
import 'pages/login_widget.dart';
import 'pages/dashboard_siswa.dart';
import 'pages/dashboard_guru.dart';
import 'pages/daftar_pertemuan_siswa.dart';
import 'pages/panduan_penggunaan_siswa.dart';
import 'pages/panduan_penggunaan_guru.dart';
import 'pages/splashscreen.dart';
import 'pages/ubah_password_siswa.dart';
import 'pages/ubah_password_guru.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'notification_service.dart'; 

// Tambahkan import halaman lain di sini jika kamu punya halaman lainnya

// Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
//   await Firebase.initializeApp();
//   NotificationService.showNotification(message);
// }

void main() async{
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  await NotificationService.initialize(); // hanya di sini!

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(const MyApp());
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Inisialisasi ulang Firebase (penting untuk background)
  await Firebase.initializeApp();

  // Bisa ditambahkan log atau proses lainnya
  print('Handling a background message: ${message.messageId}');
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aplikasi Sekolah',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.amber,
        scaffoldBackgroundColor: Colors.white,
      ),
      // Initial page saat app dibuka
      // initialRoute: '/',
      initialRoute: '/splashscreen',
      routes: {
        '/splashscreen': (context) => const SplashscreenWidget(),
        '/': (context) => const LoginWidget(),
        '/ds-siswa': (context) => const DashboardSiswaWidget(), 
        '/ds-guru': (context) => const DashboardGuruWidget(), 
        '/df-pertemuan': (context) => const DaftarPertemuanGuruWidget(),
        '/df-pertemuan-siswa': (context) => const DaftarPertemuanSiswaWidget(),
        '/panduan-guru': (context) => const PanduanPenggunaanGuru(),
        '/panduan-siswa': (context) => const PanduanPenggunaanSiswa(),
        '/ubah-password-siswa': (context) => const UbahPasswordSiswaScreen(),
        '/ubah-password-guru': (context) => const UbahPasswordGuruScreen(),
      },
    );
  }
}


