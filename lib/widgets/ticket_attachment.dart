import 'package:flutter/material.dart';

import '../models/local_image.dart';
import 'local_image_view.dart';

class TicketAttachment extends StatelessWidget {
  final LocalImage image;
  const TicketAttachment({super.key, required this.image});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 16),
      const Text(
        'Lampiran bukti error',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Semantics(
        container: true,
        image: true,
        label: 'Lampiran bukti error',
        child: LocalImageView(image: image, fit: BoxFit.contain, height: 200),
      ),
      Text(image.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      TextButton.icon(
        icon: const Icon(Icons.zoom_in),
        label: const Text('Buka Lampiran'),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              appBar: AppBar(title: const Text('Lampiran Tiket')),
              body: InteractiveViewer(
                minScale: 1,
                maxScale: 5,
                child: Center(
                  child: Image.memory(
                    image.bytes,
                    fit: BoxFit.contain,
                    semanticLabel: 'Lampiran bukti error: ${image.name}',
                    errorBuilder: (_, error, stack) =>
                        const Text('Gambar tidak dapat ditampilkan.'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
