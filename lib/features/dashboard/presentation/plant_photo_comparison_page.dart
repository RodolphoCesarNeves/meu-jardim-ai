import 'dart:io';

import 'package:flutter/material.dart';

class PlantPhotoComparisonPage extends StatefulWidget {
  const PlantPhotoComparisonPage({
    super.key,
    required this.photos,
  });

  final List<String> photos;

  @override
  State<PlantPhotoComparisonPage> createState() =>
      _PlantPhotoComparisonPageState();
}

class _PlantPhotoComparisonPageState extends State<PlantPhotoComparisonPage> {
  late String _firstPhoto;
  late String _secondPhoto;

  @override
  void initState() {
    super.initState();
    final photos = widget.photos.toSet().toList();
    _firstPhoto = photos.first;
    _secondPhoto = photos.length > 1 ? photos[1] : photos.first;
  }

  String _label(String path) {
    final index = widget.photos.indexOf(path);
    return 'Foto ${index + 1}';
  }

  Widget _photoPanel(String title, String path) {
    final file = File(path);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          AspectRatio(
            aspectRatio: 3 / 4,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: file.existsSync()
                  ? Image.file(file, fit: BoxFit.cover)
                  : const ColoredBox(
                      color: Color(0xFF26352D),
                      child: Center(
                        child: Icon(Icons.broken_image_outlined, size: 42),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos.toSet().toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Comparar fotos')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Escolha duas fotos para observar as diferenças visuais da planta.',
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _firstPhoto,
                  decoration: const InputDecoration(labelText: 'Imagem A'),
                  items: photos
                      .map((path) => DropdownMenuItem(
                            value: path,
                            child: Text(_label(path)),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _firstPhoto = value);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _secondPhoto,
                  decoration: const InputDecoration(labelText: 'Imagem B'),
                  items: photos
                      .map((path) => DropdownMenuItem(
                            value: path,
                            child: Text(_label(path)),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _secondPhoto = value);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _photoPanel('Imagem A', _firstPhoto),
              const SizedBox(width: 12),
              _photoPanel('Imagem B', _secondPhoto),
            ],
          ),
          if (_firstPhoto == _secondPhoto)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Selecione fotos diferentes para comparar a evolução.',
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}
