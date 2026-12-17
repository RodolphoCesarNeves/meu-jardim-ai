import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../diagnosis/presentation/diagnosis_page.dart';
class AddPlantPage extends StatelessWidget {
  const AddPlantPage({super.key});
  Future<void> _photo(BuildContext context, ImageSource source) async {
    final image = await ImagePicker().pickImage(source: source, imageQuality: 85);
    if (image != null && context.mounted) await Navigator.push(context, MaterialPageRoute(builder: (_) => DiagnosisPage(imagePath: image.path)));
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Adicionar planta')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Como deseja adicionar?', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      Card(child: ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Adição inteligente'), subtitle: const Text('Capturar foto (IA ainda não conectada)'), onTap: () => _photo(context, ImageSource.camera))),
      Card(child: ListTile(leading: const Icon(Icons.photo_library), title: const Text('Escolher da galeria'), onTap: () => _photo(context, ImageSource.gallery))),
      Card(child: ListTile(leading: const Icon(Icons.edit), title: const Text('Adição rápida'), onTap: () => _manual(context))),
    ]),
  );
  void _manual(BuildContext context) {
    final name = TextEditingController();
    showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(18, 20, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Cadastro manual'),
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Nome da planta')),
        const SizedBox(height: 12),
        FilledButton(onPressed: () { if (name.text.trim().isNotEmpty) Navigator.pop(ctx); }, child: const Text('Salvar')),
      ]),
    ));
  }
}
