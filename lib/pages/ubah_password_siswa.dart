import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class UbahPasswordSiswaScreen extends StatefulWidget {
  const UbahPasswordSiswaScreen({Key? key}) : super(key: key);

  @override
  State<UbahPasswordSiswaScreen> createState() => _UbahPasswordSiswaScreenState();
}

class _UbahPasswordSiswaScreenState extends State<UbahPasswordSiswaScreen> {
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isOldPasswordVisible = false;
  bool _isNewPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isLoading = false;

  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // Fungsi utama untuk mengirim data ke API
  Future<void> _submitForm() async {
    // Validasi input dari pengguna
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Ambil token dari SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        _showErrorSnackBar('Sesi Anda telah berakhir. Silakan login kembali.');
        // Arahkan ke halaman login jika token tidak ada
        Navigator.of(context).pushReplacementNamed('/');
        return;
      }

      // 2. Siapkan data untuk dikirim
      final url = Uri.parse('https://supervisi.smplab-unp.sch.id/api/siswa/change-password');
      final headers = {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      };
      final body = jsonEncode({
        'current_password': _oldPasswordController.text,
        'new_password': _newPasswordController.text,
        'new_password_confirmation': _confirmPasswordController.text,
      });

      // 3. Kirim permintaan POST
      final response = await http.post(url, headers: headers, body: body);
      final responseData = jsonDecode(response.body);

      // 4. Proses respons dari server
      if (response.statusCode == 200) {
        _showSuccessSnackBar(responseData['message'] ?? 'Password berhasil diubah!');
        // Kembali ke halaman sebelumnya setelah 1 detik agar user bisa membaca pesan
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) Navigator.of(context).pop();
      } else {
        // Tangani error dari server (misal: password lama salah)
        _showErrorSnackBar(responseData['message'] ?? 'Gagal mengubah password.');
      }
    } catch (e) {
      // Tangani error koneksi atau lainnya
      _showErrorSnackBar('Terjadi kesalahan. Periksa koneksi internet Anda.');
    } finally {
      // Pastikan loading state kembali normal
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Helper untuk menampilkan SnackBar sukses (hijau)
  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.outfit()),
        backgroundColor: Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // Helper untuk menampilkan SnackBar error (merah)
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.outfit()),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: _buildAppBar(),
      body: ListView(
        padding: const EdgeInsets.all(20.0),
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          Card(
            elevation: 2,
            shadowColor: Colors.grey.withOpacity(0.1),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildPasswordField(
                      controller: _oldPasswordController,
                      label: 'Password Lama',
                      isPasswordVisible: _isOldPasswordVisible,
                      onToggleVisibility: () => setState(() => _isOldPasswordVisible = !_isOldPasswordVisible),
                    ),
                    const SizedBox(height: 20),
                    _buildPasswordField(
                      controller: _newPasswordController,
                      label: 'Password Baru',
                      isPasswordVisible: _isNewPasswordVisible,
                      onToggleVisibility: () => setState(() => _isNewPasswordVisible = !_isNewPasswordVisible),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Password baru tidak boleh kosong';
                        if (value.length < 8) return 'Password minimal harus 8 karakter';
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    _buildPasswordField(
                      controller: _confirmPasswordController,
                      label: 'Konfirmasi Password Baru',
                      isPasswordVisible: _isConfirmPasswordVisible,
                      onToggleVisibility: () => setState(() => _isConfirmPasswordVisible = !_isConfirmPasswordVisible),
                      validator: (value) {
                        if (value != _newPasswordController.text) return 'Konfirmasi password tidak cocok';
                        return null;
                      },
                    ),
                    const SizedBox(height: 32),
                    _buildSaveButton(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Atur Ulang Password', style: GoogleFonts.outfit(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87)),
        const SizedBox(height: 8),
        Text('Jaga keamanan akunmu dengan membuat password yang kuat dan unik.', style: GoogleFonts.outfit(fontSize: 16, color: Colors.grey[600])),
      ],
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text('Ubah Password Siswa', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.black87)),
      backgroundColor: Colors.white,
      foregroundColor: Colors.black87,
      elevation: 0.5,
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required bool isPasswordVisible,
    required VoidCallback onToggleVisibility,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: !isPasswordVisible,
      style: GoogleFonts.outfit(color: Colors.black87),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.outfit(color: Colors.grey[600]),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF4A90E2), width: 1.5)),
        suffixIcon: IconButton(
          icon: Icon(isPasswordVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.grey[600]),
          onPressed: onToggleVisibility,
        ),
      ),
      validator: validator ?? (value) {
        if (value == null || value.isEmpty) return '$label tidak boleh kosong';
        return null;
      },
    );
  }

  Widget _buildSaveButton() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A90E2), Color(0xFF50E3C2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: const Color(0xFF4A90E2).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submitForm, // Nonaktifkan tombol saat loading
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          disabledBackgroundColor: Colors.grey.shade400,
        ),
        child: _isLoading
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
              )
            : Text(
                'Simpan Perubahan',
                style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
              ),
      ),
    );
  }
}