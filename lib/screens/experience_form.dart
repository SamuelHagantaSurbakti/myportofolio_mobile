import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/screens/experience_list_screen.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

class ExperienceFormPage extends StatefulWidget {
  const ExperienceFormPage({super.key});

  @override
  State<ExperienceFormPage> createState() => _ExperienceFormPageState();
}

class _ExperienceFormPageState extends State<ExperienceFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _thumbnailController = TextEditingController();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();

  String _category = 'full-time';
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isSubmitting = false;

  // key = value yang dikirim ke Django, value = label yang tampil di dropdown.
  static const Map<String, String> _categories = {
    'internship': 'Internship',
    'research': 'Research',
    'volunteer': 'Volunteer',
    'part-time': 'Part-Time',
    'full-time': 'Full-Time',
    'freelance': 'Freelance',
  };

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _thumbnailController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate({required bool isStart}) async {
    final initial = (isStart ? _startDate : _endDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;

    // Simpan sebagai UTC supaya tanggal tidak bergeser zona waktu.
    final utcDate = DateTime.utc(picked.year, picked.month, picked.day);
    setState(() {
      if (isStart) {
        _startDate = utcDate;
        _startDateController.text = _formatDate(utcDate);
      } else {
        _endDate = utcDate;
        _endDateController.text = _formatDate(utcDate);
      }
    });
  }

  bool _isValidUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _nameController.clear();
    _descriptionController.clear();
    _thumbnailController.clear();
    _startDateController.clear();
    _endDateController.clear();
    setState(() {
      _category = 'full-time';
      _startDate = null;
      _endDate = null;
    });
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // Kalau belum login, LoginScreen dibuka dulu.
    final loggedIn = await ensureLoggedIn(context);
    if (!loggedIn || !mounted) return;

    final token = context.read<AuthState>().token;
    if (token == null) return;

    final newExperience = Experience(
      title: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _category,
      thumbnail: _thumbnailController.text.trim(),
      startedAt: _startDate!,
      endedAt: _endDate,
    );

    setState(() {
      _isSubmitting = true;
    });

    try {
      final created = await context.read<ApiClient>().createExperience(
        newExperience,
        token: token,
      );
      if (!mounted) return;

      final goToList = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Experience berhasil ditambahkan!'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nama: ${created.title}'),
                Text(
                  'Kategori: ${_categories[created.category] ?? created.category}',
                ),
                Text('Deskripsi: ${created.description}'),
                if (created.thumbnail.isNotEmpty)
                  Text('URL Thumbnail: ${created.thumbnail}'),
                Text(
                  'Tanggal Dimulai: ${_formatDate(created.startedAt.toUtc())}',
                ),
                Text(
                  'Tanggal Selesai: '
                  '${created.endedAt == null ? "-" : _formatDate(created.endedAt!.toUtc())}',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Tambah lagi'),
              onPressed: () => Navigator.pop(context, false),
            ),
            TextButton(
              child: const Text('Lihat daftar'),
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      );

      if (!mounted) return;

      if (goToList == true) {
        // ExperienceListScreen baru -> initState memanggil getExperiences()
        // lagi, jadi entri baru langsung muncul.
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ExperienceListScreen()),
        );
        return;
      }

      _resetForm();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        // Token tidak valid/kedaluwarsa: logout lalu minta login ulang.
        await context.read<AuthState>().logout();
        if (!mounted) return;
        _showSnackBar('Sesi berakhir (401). Silakan login ulang.');
        await ensureLoggedIn(context);
      } else {
        _showSnackBar('Gagal menambahkan experience (status ${e.statusCode}).');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  InputDecoration _decoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint ?? label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5.0)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Add Experience',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: const LeftDrawer(),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // === Nama Experience ===
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: TextFormField(
                  controller: _nameController,
                  decoration: _decoration(
                    'Nama Experience',
                    hint: 'Contoh: Software Engineer Intern',
                  ),
                  validator: (value) {
                    final v = value?.trim() ?? '';
                    if (v.isEmpty) return 'Nama experience tidak boleh kosong!';
                    if (v.length < 3) {
                      return 'Nama experience minimal 3 karakter!';
                    }
                    if (v.length > 100) {
                      return 'Nama experience maksimal 100 karakter!';
                    }
                    return null;
                  },
                ),
              ),

              // === Deskripsi Experience ===
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: TextFormField(
                  controller: _descriptionController,
                  maxLines: 5,
                  decoration: _decoration(
                    'Deskripsi Experience',
                    hint: 'Ceritakan peran dan kontribusimu...',
                  ),
                  validator: (value) {
                    final v = value?.trim() ?? '';
                    if (v.isEmpty) {
                      return 'Deskripsi experience tidak boleh kosong!';
                    }
                    if (v.length < 10) return 'Deskripsi minimal 10 karakter!';
                    if (v.length > 500) {
                      return 'Deskripsi maksimal 500 karakter!';
                    }
                    return null;
                  },
                ),
              ),

              // === Kategori Experience ===
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: DropdownButtonFormField<String>(
                  decoration: _decoration('Kategori Experience'),
                  initialValue: _category,
                  items: _categories.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      )
                      .toList(),
                  onChanged: (String? newValue) {
                    if (newValue == null) return;
                    setState(() {
                      _category = newValue;
                    });
                  },
                ),
              ),

              // === URL Thumbnail ===
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: TextFormField(
                  controller: _thumbnailController,
                  keyboardType: TextInputType.url,
                  decoration: _decoration(
                    'URL Thumbnail Experience (16 : 9)',
                    hint: 'https://drive.google.com/thumbnail?id=...&sz=w1000',
                  ),
                  validator: (value) {
                    final v = value?.trim() ?? '';
                    if (v.isEmpty) return 'URL thumbnail tidak boleh kosong!';
                    if (!_isValidUrl(v)) {
                      return 'Format URL tidak valid (harus diawali http:// atau https://)!';
                    }
                    return null;
                  },
                ),
              ),

              // === Tanggal Dimulai ===
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: TextFormField(
                  controller: _startDateController,
                  readOnly: true,
                  decoration: _decoration('Tanggal Dimulai')
                      .copyWith(suffixIcon: const Icon(Icons.calendar_today)),
                  onTap: () => _pickDate(isStart: true),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Tanggal dimulai harus dipilih!';
                    }
                    return null;
                  },
                ),
              ),

              // === Tanggal Selesai (opsional) ===
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: TextFormField(
                  controller: _endDateController,
                  readOnly: true,
                  decoration: _decoration('Tanggal Selesai (opsional)')
                      .copyWith(suffixIcon: const Icon(Icons.calendar_today)),
                  onTap: () => _pickDate(isStart: false),
                  validator: (value) {
                    if (value == null || value.isEmpty) return null;
                    if (_startDate != null &&
                        _endDate != null &&
                        _endDate!.isBefore(_startDate!)) {
                      return 'Tanggal selesai tidak boleh sebelum tanggal dimulai!';
                    }
                    return null;
                  },
                ),
              ),

              // === Tombol Simpan ===
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Simpan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
