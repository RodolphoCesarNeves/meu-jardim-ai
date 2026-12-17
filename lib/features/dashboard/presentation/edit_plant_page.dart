import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../plants/domain/plant.dart';
class EditPlantPage extends StatefulWidget {
  const EditPlantPage({super.key, required this.plant});
  final Plant plant;
  @override
  State<EditPlantPage> createState() => _EditPlantPageState();
}
class _EditPlantPageState extends State<EditPlantPage> {
  final _form = GlobalKey<FormState>();
  final _potSize = TextEditingController();
  String _environment = 'Externo';
  String _method = 'Solo';
  String _pot = 'Cerâmica';
  DateTime _since = DateTime.now();
  final Set<String> _substrates = {};
  static const _options = ['Cactos e suculentas', 'Fibra de coco / turfa', 'Argila expandida (LECA)', 'Casca / mix para orquídeas', 'Composto para sementes'];
  @override
  void dispose() { _potSize.dispose(); super.dispose(); }
  Future<void> _photo() async { await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85); }
  Future<void> _date() async {
    final value = await showDatePicker(context: context, firstDate: DateTime(2000), lastDate: DateTime.now(), initialDate: _since);
    if (value != null) setState(() => _since = value);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Editar Planta')),
    body: Form(key: _form, child: ListView(padding: const EdgeInsets.all(18), children: [
      OutlinedButton.icon(onPressed: _photo, icon: const Icon(Icons.add_a_photo), label: const Text('Alterar foto')),
      Text(widget.plant.name, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
      Text(widget.plant.scientificName, style: const TextStyle(color: AppColors.muted)),
      _dropdown('Ambiente', _environment, ['Interno', 'Externo'], (v) => setState(() => _environment = v)),
      _dropdown('Método de cultivo', _method, ['Solo', 'Hidroponia', 'Semi-hidroponia'], (v) => setState(() => _method = v)),
      const Text('Tamanho do vaso'),
      TextFormField(controller: _potSize, decoration: const InputDecoration(hintText: 'Ex.: 25 cm'), validator: (v) => (v?.length ?? 0) > 30 ? 'Máximo de 30 caracteres.' : null),
      _dropdown('Tipo de vaso', _pot, ['Cerâmica', 'Plástico', 'Cimento', 'Autoirrigável'], (v) => setState(() => _pot = v)),
      const Text('Substratos'),
      Wrap(spacing: 6, children: _options.map((v) => FilterChip(label: Text(v), selected: _substrates.contains(v), onSelected: (s) => setState(() => s ? _substrates.add(v) : _substrates.remove(v))).toList()),
      OutlinedButton.icon(onPressed: _date, icon: const Icon(Icons.calendar_month), label: Text(_since.toIso8601String().split('T').first)),
      OutlinedButton(onPressed: () => _info('Dividir planta', 'Funcionalidade ainda não disponível.'), child: const Text('Dividir planta...')),
      TextButton(onPressed: () => _info('Arquivar planta', 'Persistência ainda não conectada.'), child: const Text('Arquivar planta')),
      TextButton(onPressed: () => _info('Excluir planta', 'Persistência ainda não conectada.'), child: const Text('Excluir planta')),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'))),
        Expanded(child: FilledButton(onPressed: () { if (_form.currentState!.validate()) Navigator.pop(context); }, child: const Text('Salvar'))),
      ]),
    ])),
  );
  Widget _dropdown(String label, String value, List<String> values, ValueChanged<String> change) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const SizedBox(height: 12), Text(label),
    DropdownButtonFormField<String>(value: value, items: values.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) { if (v != null) change(v); }),
  ]);
  void _info(String title, String message) => showDialog<void>(context: context, builder: (ctx) => AlertDialog(title: Text(title), content: Text(message), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))]));
}
