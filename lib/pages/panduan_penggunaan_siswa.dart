import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

class PanduanPenggunaanSiswa extends StatelessWidget {
  const PanduanPenggunaanSiswa({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // AppBar disesuaikan dengan tema Modern & Ilustratif
      appBar: AppBar(
        title: Text(
          'Panduan Penggunaan Siswa',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        backgroundColor: Colors.white, // Latar belakang putih
        foregroundColor: Colors.black87, // Warna ikon (tombol kembali) menjadi gelap
        elevation: 0.5, // Bayangan tipis untuk memisahkan dari konten
      ),
      // Body tetap sama untuk menampilkan PDF
      body: SfPdfViewer.asset('assets/panduan_siswa.pdf'),
    );
  }
}