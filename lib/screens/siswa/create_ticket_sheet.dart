import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/local_image.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/ticket_provider.dart';
import '../../theme.dart';
import '../../utils/result.dart';
import '../../widgets/image_upload_field.dart';

class CreateTicketSheet extends StatefulWidget {
  final Future<LocalImage?> Function()? pickImage;
  const CreateTicketSheet({super.key, this.pickImage});

  @override
  State<CreateTicketSheet> createState() => _CreateTicketSheetState();
}

class _CreateTicketSheetState extends State<CreateTicketSheet> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _errorCode = TextEditingController();
  String _category = 'PHP & MySQL';
  String? _error;
  LocalImage? _attachment;
  bool _picking = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _errorCode.dispose();
    super.dispose();
  }

  void _submit() {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) {
      setState(() => _error = 'Silakan masuk terlebih dahulu.');
      return;
    }
    final result = context.read<TicketProvider>().addTicket(
      TicketModel(
        id: 't${DateTime.now().microsecondsSinceEpoch}',
        authorId: user.id,
        authorName: user.name,
        authorKelas: user.kelas,
        title: _title.text,
        description: _description.text,
        errorCode: _errorCode.text,
        category: _category,
        attachment: _attachment,
        createdAt: DateTime.now(),
      ),
    );
    if (result is Failure<TicketModel>) {
      setState(() => _error = result.message);
      return;
    }
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tiket berhasil dibuat!'),
        backgroundColor: AppTheme.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Buat Tiket Baru',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup formulir tiket',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              itemHeight: null,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: [
                'PHP & MySQL',
                'HTML & CSS',
                'JavaScript',
                'Python',
                'Keamanan Web',
                'Umum',
              ].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: 'Judul Error',
                hintText: 'Contoh: Error koneksi database PHP',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _description,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Deskripsi Masalah',
                alignLabelWithHint: true,
                hintText: 'Jelaskan masalah yang kamu hadapi...',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _errorCode,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Pesan Error (opsional)',
                alignLabelWithHint: true,
                hintText: 'Paste error message disini...',
              ),
            ),
            const SizedBox(height: 16),
            ImageUploadField(
              value: _attachment,
              label: 'Lampiran bukti error (opsional)',
              pickImage: widget.pickImage,
              onBusyChanged: (busy) => setState(() => _picking = busy),
              onChanged: (image) => setState(() => _attachment = image),
            ),
            const SizedBox(height: 24),
            if (_error != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppTheme.error),
                ),
              ),
              const SizedBox(height: 12),
            ],
            ElevatedButton(
              onPressed: _picking ? null : _submit,
              child: const Text('Kirim Tiket'),
            ),
          ],
        ),
      ),
    ),
  );
}
