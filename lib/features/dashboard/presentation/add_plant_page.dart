import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../../plants/data/plant_providers.dart';
import '../../plants/domain/plant.dart';
import '../../diagnosis/presentation/diagnosis_page.dart';

class AddPlantPage extends ConsumerWidget {
  const AddPlantPage({super.key});

  Future<void> _photo(BuildContext context, ImageSource source) async {
    try {
      final image = await ImagePicker().pickImage(source: source, imageQuality: 85);
      if (image != null && context.mounted) {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => DiagnosisPage(imagePath: image.path)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível abrir a câmera ou galeria.')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Adicionar planta')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Como deseja adicionar?', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      Card(child: ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Adição inteligente'), subtitle: const Text('Capturar foto (IA ainda não conectada)'), onTap: () => _photo(context, ImageSource.camera))),
      Card(child: ListTile(leading: const Icon(Icons.photo_library), title: const Text('Escolher da galeria'), onTap: () => _photo(context, ImageSource.gallery))),
      Card(child: ListTile(leading: const Icon(Icons.edit), title: const Text('Adição rápida'), onTap: () => _manual(context, ref))),
    ]),
  );

  Future<void> _manual(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final species = TextEditingController();
    final location = TextEditingController(text: 'Quintal');
    final formKey = GlobalKey<FormState>();
    final plant = await showModalBottomSheet<Plant>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(18, 20, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Cadastro manual', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Nome popular'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o nome da planta.' : null),
            const SizedBox(height: 10),
            TextField(controller: species, decoration: const InputDecoration(labelText: 'Espécie (opcional)')),
            const SizedBox(height: 10),
            TextField(controller: location, decoration: const InputDecoration(labelText: 'Localização')),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(ctx, Plant(
                  id: const Uuid().v4(),
                  name: name.text.trim(),
                  scientificName: species.text.trim(),
                  health: 100,
                  location: location.text.trim().isEmpty ? 'Não informado' : location.text.trim(),
                  nextTask: 'Definir primeira rotina de cuidados',
                  overdueDays: 0,
                  createdAt: DateTime.now(),
                ));
              },
              child: const Text('Salvar planta'),
            ),
          ]),
        ),
      ),
    );
    name.dispose();
    species.dispose();
    location.dispose();
    if (plant != null) {
      try {
        await ref.read(plantStoreProvider).add(plant);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Planta cadastrada e salva neste dispositivo.')));
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível salvar a planta.')));
        }
      }
    }
  }
}
