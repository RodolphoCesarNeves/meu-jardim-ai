import 'dart:io';
import 'package:flutter/material.dart';
import '../../plants/domain/plant.dart';
import 'package:image_picker/image_picker.dart';
import '../../plants/data/plant_photo_storage.dart';

class EditPlantPage extends StatefulWidget {
  const EditPlantPage({super.key, required this.plant});
  final Plant plant;
  @override
  State<EditPlantPage> createState() => _EditPlantPageState();
}

class _EditPlantPageState extends State<EditPlantPage> {
  final _form = GlobalKey<FormState>();
  final _potSize = TextEditingController();
  final _name = TextEditingController();
  final _scientificName = TextEditingController();
  late String _environment;
  late String _method;
  late String _pot;
  late DateTime _since;
  late final Set<String> _substrates;
  late final Set<int> _fruitingMonths;
  late final Set<int> _harvestMonths;
  late bool _isFruitBearing;
  static const _monthNames = ['Jan','Fev','Mar','Abr','Mai','Jun','Jul','Ago','Set','Out','Nov','Dez'];
  String? _photoPath;
  bool _saving = false;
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
    _name.text = widget.plant.name;
    _scientificName.text = widget.plant.scientificName;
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
    _photoPath = widget.plant.imagePath;
    _isFruitBearing = widget.plant.isFruitBearing;
    _fruitingMonths = {...widget.plant.fruitingMonths};
    _harvestMonths = {...widget.plant.harvestMonths};
  }

  @override
  void dispose() {
    _potSize.dispose();
    _name.dispose();
    _scientificName.dispose();
    super.dispose();
  }

  Future<void> _photo() async {
    await showModalBottomSheet<void>(context: context, builder: (ctx) => SafeArea(child: Wrap(children: [
      ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Tirar foto'), onTap: () { Navigator.pop(ctx); _pick(ImageSource.camera); }),
      ListTile(leading: const Icon(Icons.photo_library), title: const Text('Escolher da galeria'), onTap: () { Navigator.pop(ctx); _pick(ImageSource.gallery); }),
    ])));
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final image = await ImagePicker().pickImage(source: source, imageQuality: 88, maxWidth: 1800);
      if (image != null && mounted) setState(() => _photoPath = image.path);
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Falha ao obter foto: $e'))); }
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

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    final method = switch (_method) {
      'Hidroponia' => GrowingMethod.hydroponic,
      'Semi-hidroponia' => GrowingMethod.semiHydroponic,
      _ => GrowingMethod.soil,
    };
    try {
    var savedPhoto = widget.plant.imagePath;
    if (_photoPath != null && _photoPath != widget.plant.imagePath && await File(_photoPath!).exists()) {
      savedPhoto = await PlantPhotoStorage().persist(_photoPath!, widget.plant.id);
    }
    final updated = widget.plant.copyWith(
      name: _name.text.trim(),
      scientificName: _scientificName.text.trim(),
      environment: _environment == 'Interno' ? PlantEnvironment.indoor : PlantEnvironment.outdoor,
      method: method,
      potSize: _potSize.text.trim(),
      potType: _pot,
      substrates: _substrates.toList(),
      imagePath: savedPhoto,
      createdAt: _since,
      isFruitBearing: _isFruitBearing,
      fruitingMonths: _isFruitBearing ? (_fruitingMonths.toList()..sort()) : const [],
      harvestMonths: _isFruitBearing ? (_harvestMonths.toList()..sort()) : const [],
    );
    if (mounted) Navigator.pop(context, updated);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível salvar a foto: $e')));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Editar Planta')),
    body: SafeArea(child: Form(
      key: _form,
      child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 32), children: [
        OutlinedButton.icon(onPressed: _photo, icon: const Icon(Icons.add_a_photo), label: Text(_photoPath == null ? 'Alterar foto' : 'Foto selecionada')),
        if (_photoPath != null && File(_photoPath!).existsSync()) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.file(File(_photoPath!), height: 170, fit: BoxFit.cover))),
        TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Nome comum'), validator: (v) => (v?.trim().isEmpty ?? true) ? 'Informe o nome da planta.' : null),
        const SizedBox(height: 8),
        TextFormField(controller: _scientificName, decoration: const InputDecoration(labelText: 'Espécie / nome científico')),
        const SizedBox(height: 8),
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
        _fruitBearingFields(),
        OutlinedButton.icon(onPressed: _date, icon: const Icon(Icons.calendar_month), label: Text(_since.toIso8601String().split('T').first)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'))),
          const SizedBox(width: 8),
          Expanded(child: FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Salvando...' : 'Salvar alterações'))),
        ]),
      ]),
    )),
  );


  Widget _fruitBearingFields() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Esta planta é frutífera?'),
        subtitle: const Text('Ative para informar os períodos de frutificação e colheita.'),
        value: _isFruitBearing,
        onChanged: (value) => setState(() {
          _isFruitBearing = value;
          if (!value) { _fruitingMonths.clear(); _harvestMonths.clear(); }
        }),
      ),
      if (_isFruitBearing) ...[
        const Text('Início da frutificação', style: TextStyle(fontWeight: FontWeight.w600)),
        const Text('Selecione os meses em que normalmente começa a frutificar.'),
        _monthPicker(_fruitingMonths),
        const SizedBox(height: 12),
        const Text('Meses de colheita', style: TextStyle(fontWeight: FontWeight.w600)),
        const Text('Selecione os meses em que os frutos costumam estar prontos.'),
        _monthPicker(_harvestMonths),
      ],
    ],
  );

  Widget _monthPicker(Set<int> selected) => Wrap(
    spacing: 6, runSpacing: 4,
    children: List.generate(12, (index) {
      final month = index + 1;
      return FilterChip(
        label: Text(_monthNames[index]),
        selected: selected.contains(month),
        onSelected: (value) => setState(() => value ? selected.add(month) : selected.remove(month)),
      );
    }),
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
