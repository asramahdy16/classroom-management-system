import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';


class DaftarPertemuanGuruWidget extends StatefulWidget {
  const DaftarPertemuanGuruWidget({super.key});

  @override
  State<DaftarPertemuanGuruWidget> createState() => _DaftarPertemuanGuruWidgetState();
}

class _DaftarPertemuanGuruWidgetState extends State<DaftarPertemuanGuruWidget> {
  late String token;
  late String idCourse;
  List<dynamic> dataPertemuan = [];
  bool isLoading = true;
  String? errorMessage;
  String courseTitle = "Daftar Pertemuan"; // Judul Default

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    token = args['token'];
    idCourse = args['courseId'];
    fetchPertemuan();
  }

  Future<void> fetchPertemuan() async {
    setState(() => isLoading = true);
    errorMessage = null;

    try {
      final response = await http.get(
        Uri.parse('https://supervisi.smplab-unp.sch.id/api/guru/courses/$idCourse/pertemuan'),
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            dataPertemuan = result['data'];
            // Ambil judul dari course di pertemuan pertama jika ada
            if(dataPertemuan.isNotEmpty && dataPertemuan.first['course'] != null){
              courseTitle = dataPertemuan.first['course']['title'] ?? "Daftar Pertemuan";
            }
          });
        }
      } else {
        throw Exception('Gagal memuat daftar pertemuan (Status: ${response.statusCode})');
      }
    } catch (e) {
      errorMessage = 'Terjadi kesalahan: ${e.toString()}';
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void _showPertemuanModal({bool isView = false, Map<String, dynamic>? data}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
      ),
      builder: (_) => TambahPertemuanForm(
        token: token,
        idCourse: idCourse,
        onSuccess: fetchPertemuan,
        isView: isView,
        data: data,
        idPertemuan: data != null ? (data['id'] ?? data['id_pertemuan']).toString() : null,
      ),
    );
  }

  void _showRefleksiModal(String idPertemuan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
      ),
      builder: (_) => RefleksiForm(
        idPertemuan: idPertemuan,
        token: token,
        onSuccess: fetchPertemuan,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: _buildAppBar(),
      floatingActionButton: _buildFloatingActionButton(),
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

  Widget _buildFloatingActionButton() {
    return FloatingActionButton(
      onPressed: () => _showPertemuanModal(),
      backgroundColor: const Color(0xFF6366F1),
      child: const Icon(Icons.add, color: Colors.white),
    );
  }

  Widget _buildContent() {
    return RefreshIndicator(
      onRefresh: fetchPertemuan,
      child: dataPertemuan.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event_note_outlined, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  Text('Belum ada pertemuan',
                      style: GoogleFonts.outfit(color: Colors.grey[600], fontSize: 18)),
                  const SizedBox(height: 8),
                  Text('Ketuk tombol + untuk menambah',
                      style: GoogleFonts.outfit(color: Colors.grey[500], fontSize: 14)),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 96), // Padding bawah untuk FAB
              itemCount: dataPertemuan.length,
              itemBuilder: (context, index) {
                final pertemuan = dataPertemuan[index];
                return _buildPertemuanCard(pertemuan);
              },
            ),
    );
  }

  Widget _buildPertemuanCard(Map<String, dynamic> pertemuan) {
    final bool sudahRefleksi = pertemuan['sudah_refleksi'] == true || pertemuan['refleksi'] != null;
    return Card(
      elevation: 3,
      shadowColor: Colors.grey.withOpacity(0.15),
      margin: const EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pertemuan['nama_pertemuan'] ?? 'Tanpa Nama',
                style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 4),
            Text(pertemuan['topik'] ?? 'Tanpa Topik',
                style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey[700])),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.calendar_today_outlined, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 8),
                Text(pertemuan['tanggal_pertemuan'] ?? '-',
                    style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey[700])),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _buildActionButton(Icons.visibility_outlined, 'Lihat', Colors.blue.shade700,
                    () => _showPertemuanModal(isView: true, data: pertemuan)),
                _buildActionButton(Icons.edit_outlined, 'Ubah', Colors.orange.shade800,
                    () => _showPertemuanModal(isView: false, data: pertemuan)),
                _buildActionButton(
                  sudahRefleksi ? Icons.check_circle : Icons.bookmark_add_outlined,
                  'Refleksi',
                  Colors.green.shade600,
                  sudahRefleksi ? null : () {
                    final idPertemuan = (pertemuan['id'] ?? pertemuan['id_pertemuan'])?.toString();
                    if (idPertemuan != null) _showRefleksiModal(idPertemuan);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, Color color, VoidCallback? onPressed) {
    return TextButton.icon(
      icon: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        disabledForegroundColor: Colors.grey.shade400,
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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

// FORM TAMBAH/EDIT DENGAN GAYA MODERN
class TambahPertemuanForm extends StatefulWidget {
  final bool isView;
  final String token;
  final String idCourse;
  final VoidCallback onSuccess;
  final Map<String, dynamic>? data;
  final String? idPertemuan;

  const TambahPertemuanForm(
      {super.key,
      required this.isView,
      required this.token,
      required this.idCourse,
      required this.onSuccess,
      this.data,
      this.idPertemuan});

  @override
  State<TambahPertemuanForm> createState() => _TambahPertemuanFormState();
}

class _TambahPertemuanFormState extends State<TambahPertemuanForm> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _topikController = TextEditingController();
  final TextEditingController _capaianController = TextEditingController();
  final TextEditingController _indikatorController = TextEditingController();
  final TextEditingController _komentarController = TextEditingController();
  final TextEditingController _tanggalController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.data != null) {
      _namaController.text = widget.data!['nama_pertemuan'] ?? '';
      _topikController.text = widget.data!['topik'] ?? '';
      _capaianController.text = widget.data!['capaian_pembelajaran'] ?? '';
      _indikatorController.text = widget.data!['indikator'] ?? '';
      _komentarController.text = widget.data!['komentar'] ?? 'Belum ada komentar dari supervisor.';
      _tanggalController.text = widget.data!['tanggal_pertemuan'] ?? '';
    }
  }

  Future<void> _pickDate() async {
    if (widget.isView) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF6366F1),
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      _tanggalController.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    
    final isEditing = widget.data != null && widget.idPertemuan != null;
    final url = isEditing
        ? 'https://supervisi.smplab-unp.sch.id/api/guru/pertemuan/${widget.idPertemuan}'
        : 'https://supervisi.smplab-unp.sch.id/api/guru/pertemuan';

    final body = {
      if (!isEditing) "id_course": widget.idCourse,
      "nama_pertemuan": _namaController.text,
      "topik": _topikController.text,
      "capaian_pembelajaran": _capaianController.text,
      "indikator": _indikatorController.text,
      "tanggal_pertemuan": _tanggalController.text,
    };
    
    try {
      final response = await (isEditing
          ? http.put(Uri.parse(url), headers: {'Authorization': 'Bearer ${widget.token}', 'Content-Type': 'application/json'}, body: jsonEncode(body))
          : http.post(Uri.parse(url), headers: {'Authorization': 'Bearer ${widget.token}', 'Content-Type': 'application/json'}, body: jsonEncode(body)));

      if (response.statusCode == 200 || response.statusCode == 201) {
        if(mounted) Navigator.pop(context);
        widget.onSuccess();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isEditing ? 'Pertemuan berhasil diubah' : 'Pertemuan berhasil ditambahkan'), backgroundColor: Colors.green.shade600));
      } else {
        throw Exception('Gagal menyimpan data (Status: ${response.statusCode})');
      }
    } catch(e) {
       ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red.shade600));
    } finally {
       if(mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      padding: MediaQuery.of(context).viewInsets,
      duration: const Duration(milliseconds: 200),
      curve: Curves.decelerate,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
              const SizedBox(height: 24),
              Text(widget.isView ? 'Detail Pertemuan' : (widget.data != null ? 'Ubah Pertemuan' : 'Tambah Pertemuan'), style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    _buildTextField('Nama Pertemuan', _namaController, readOnly: widget.isView),
                    _buildTextField('Topik', _topikController, readOnly: widget.isView),
                    _buildTextField('Capaian Pembelajaran', _capaianController, readOnly: widget.isView, maxLines: 3),
                    _buildTextField('Indikator', _indikatorController, readOnly: widget.isView, maxLines: 3),
                    if (widget.isView) _buildTextField('Komentar Supervisor', _komentarController, readOnly: true, maxLines: 3),
                    _buildDateField('Tanggal Pertemuan', _tanggalController),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (!widget.isView) _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool readOnly = false, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        readOnly: readOnly,
        maxLines: maxLines,
        style: GoogleFonts.outfit(color: Colors.black87),
        decoration: _inputDecoration(label),
        validator: (value) => (value == null || value.isEmpty) ? '$label tidak boleh kosong' : null,
      ),
    );
  }

  Widget _buildDateField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        readOnly: true,
        style: GoogleFonts.outfit(color: Colors.black87),
        decoration: _inputDecoration(label).copyWith(
          suffixIcon: widget.isView ? null : Icon(Icons.calendar_month_outlined, color: Colors.grey[600]),
        ),
        onTap: widget.isView ? null : _pickDate,
        validator: (value) => (value == null || value.isEmpty) ? '$label tidak boleh kosong' : null,
      ),
    );
  }
  
  Widget _buildSubmitButton(){
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6366F1),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        child: _isLoading 
          ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3)) 
          : Text(widget.data != null ? 'Simpan Perubahan' : 'Tambah Pertemuan'),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.outfit(color: Colors.grey[600]),
      filled: true,
      fillColor: Colors.grey.shade100,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.red.shade400, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.red.shade400, width: 2),
      ),
    );
  }
}

// FORM REFLEKSI DENGAN GAYA MODERN
class RefleksiForm extends StatefulWidget {
  final String idPertemuan;
  final String token;
  final VoidCallback onSuccess;

  const RefleksiForm({super.key, required this.idPertemuan, required this.token, required this.onSuccess});

  @override
  State<RefleksiForm> createState() => _RefleksiFormState();
}

class _RefleksiFormState extends State<RefleksiForm> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  Future<void> _submitRefleksi() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
        final response = await http.post(
        Uri.parse('https://supervisi.smplab-unp.sch.id/api/guru/refleksi'),
        headers: {'Authorization': 'Bearer ${widget.token}', 'Content-Type': 'application/json'},
        body: jsonEncode({"id_pertemuan": widget.idPertemuan, "refleksi": _controller.text}),
      );
       if (response.statusCode == 200 || response.statusCode == 201) {
        if(mounted) Navigator.pop(context);
        widget.onSuccess();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Refleksi berhasil dikirim'), backgroundColor: Colors.green));
      } else {
        throw Exception('Gagal mengirim refleksi (Status: ${response.statusCode})');
      }
    } catch(e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    } finally {
       if(mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      padding: MediaQuery.of(context).viewInsets,
      duration: const Duration(milliseconds: 200),
      curve: Curves.decelerate,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
              const SizedBox(height: 24),
              Text('Tulis Refleksi', style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextFormField(
                controller: _controller,
                maxLines: 5,
                style: GoogleFonts.outfit(color: Colors.black87),
                validator: (value) => value == null || value.isEmpty ? 'Refleksi tidak boleh kosong' : null,
                decoration: _inputDecoration("Tulis refleksi Anda mengenai pertemuan ini..."),
              ),
              const SizedBox(height: 24),
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitButton(){
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submitRefleksi,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6366F1),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        child: _isLoading 
          ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3)) 
          : const Text('Kirim Refleksi'),
      ),
    );
  }

    InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      hintText: label,
      alignLabelWithHint: true,
      hintStyle: GoogleFonts.outfit(color: Colors.grey[500]),
      filled: true,
      fillColor: Colors.grey.shade100,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
       focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2),
      ),
    );
  }
}

