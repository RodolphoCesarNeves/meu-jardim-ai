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
  late String _environment;
  late String _method;
  late String _pot;
  late DateTime _since;
  late final Set<String> _substrates;
  String? _photoPath;
  static const _options = [
    'Cactos e suculentas',
    'Fibra de coco / turfa',
    'Argila expandida (LECA)',
    'Casca / mix para orquídeas',
    'Composto para sementes',
  ];

  @override
  void initState() {
    super.initState();
    _environment = widget.plant.environment == PlantEnvironment.indoor ? 'Interno' : 'Externo';
    _method = switch (widget.plant.method) {
      GrowingMethod.soil => 'Solo',
      GrowingMethod.hydroponic => 'Hidroponia',
      GrowingMethod.semiHydroponic => 'Semi-hidroponia',
    };
    _pot = widget.plant.potType;
    _potSize.text = widget.plant.potSize;
    _substrates = {...widget.plant.substrates};
    _since = widget.plant.createdAt ?? DateTime.now();
  }

  @override
  void dispose() {
    _potSize.dispose();
    super.dispose();
  }

  Future<void> _photo() async {
    try {
      final image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (image != null) setState(() => _photoPath = image.path);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível abrir a galeria.')));
    }
  }

  Future<void> _date() async {
    final value = await showDatePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDate: _since.isAfter(DateTime.now()) ? DateTime.now() : _since,
    );
    if (value != null) setState(() => _since = value);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final method = switch (_method) {
      'Hidroponia' => GrowingMethod.hydroponic,
      'Semi-hidroponia' => GrowingMethod.semiHydroponic,
      _ => GrowingMethod.soil,
    };
    final updated = widget.plant.copyWith(
      environment: _environment == 'Interno' ? PlantEnvironment.indoor : PlantEnvironment.outdoor,
      method: method,
      potSize: _potSize.text.trim(),
      potType: _pot,
      substrates: _substrates.toList(),
      imagePath: _photoPath,
      createdAt: _since,
    );
    Navigator.pop(context, updated);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Editar Planta')),
    body: Form(
      key: _form,
      child: ListView(padding: const EdgeInsets.all(18), children: [
        OutlinedButton.icon(onPressed: _photo, icon: const Icon(Icons.add_a_photo), label: Text(_photoPath == null ? 'Alterar foto' : 'Foto selecionada')),
        Text(widget.plant.name, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
        Text(widget.plant.scientificName, style: const TextStyle(color: AppColors.muted)),
        _dropdown('Ambiente', _environment, ['Interno', 'Externo'], (v) => setState(() => _environment = v)),
        _dropdown('Método de cultivo', _method, ['Solo', 'Hidroponia', 'Semi-hidroponia'], (v) => setState(() => _method = v)),
        const Text('Tamanho do vaso'),
        TextFormField(controller: _potSize, decoration: const InputDecoration(hintText: 'Ex.: 25 cm'), validator: (v) => (v?.length ?? 0) > 30 ? 'Máximo de 30 caracteres.' : null),
        _dropdown('Tipo de vaso', _pot, ['Cerâmica', 'Plástico', 'Cimento', 'Autoirrigável'], (v) => setState(() => _pot = v)),
        const Text('Substratos'),
        Wrap(
          spacing: 6,
          children: _options.map((v) => FilterChip(
            label: Text(v),
            selected: _substrates.contains(v),
            onSelected: (selected) => setState(() => selected ? _substrates.add(v) : _substrates.remove(v)),
          )).toList(),
        ),
        OutlinedButton.icon(onPressed: _date, icon: const Icon(Icons.calendar_month), label: Text(_since.toIso8601String().split('T').first)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'))),
          const SizedBox(width: 8),
          Expanded(child: FilledButton(onPressed: _save, child: const Text('Salvar alterações'))),
        ]),
      ]),
    ),
  );

  Widget _dropdown(String label, String value, List<String> values, ValueChanged<String> change) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 12),
      Text(label),
      DropdownButtonFormField<String>(
        value: value,
        items: values.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) { if (v != null) change(v); },
      ),
    ],
  );
}
