import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../plants/data/plant_photo_storage.dart';
import '../../plants/data/plant_providers.dart';
import '../../plants/domain/plant.dart';
import '../../diagnosis/domain/plant_analysis.dart';
import '../../diagnosis/presentation/diagnosis_page.dart';

class AddPlantPage extends ConsumerStatefulWidget {
  const AddPlantPage({super.key});
  @override
  ConsumerState<AddPlantPage> createState() => _AddPlantPageState();
}
class _AddPlantPageState extends ConsumerState<AddPlantPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _species = TextEditingController(), _location = TextEditingController(text: 'Quintal'), _potSize = TextEditingController();
  String _environment = 'Externo', _method = 'Solo', _pot = 'Cerâmica';
  final Set<String> _substrates = {};
  String? _photoPath;
  bool _saving = false;
  static const _substrateOptions = ['Cactos e suculentas','Fibra de coco / turfa','Argila expandida (LECA)','Casca / mix para orquídeas','Composto para sementes'];
  @override
  void dispose() { _name.dispose(); _species.dispose(); _location.dispose(); _potSize.dispose(); super.dispose(); }

  Future<void> _pick(ImageSource source) async {
    try {
      final image = await ImagePicker().pickImage(source: source, imageQuality: 88, maxWidth: 1800);
      if (image != null && mounted) setState(() => _photoPath = image.path);
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível obter a foto: $e'))); }
  }
  Future<void> _photoOptions() async => showModalBottomSheet<void>(context: context, builder: (ctx) => SafeArea(child: Wrap(children: [
    ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Tirar foto'), onTap: () { Navigator.pop(ctx); _pick(ImageSource.camera); }),
    ListTile(leading: const Icon(Icons.photo_library), title: const Text('Escolher da galeria'), onTap: () { Navigator.pop(ctx); _pick(ImageSource.gallery); }),
  ])));
  Future<void> _identifyWithGemini() async {
    final result = await Navigator.push<PlantAnalysis>(context, MaterialPageRoute(builder: (_) => DiagnosisPage(imagePath: _photoPath)));
    if (result != null && mounted) {
      setState(() {
        if (_name.text.trim().isEmpty || _name.text == 'Planta') _name.text = result.commonName;
        if (_species.text.trim().isEmpty || _species.text == 'Não identificada') _species.text = result.scientificName;
      });
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    try {
      final photo = _photoPath == null ? null : await PlantPhotoStorage().persist(_photoPath!, id);
      final plant = Plant(id:id, name:_name.text.trim(), scientificName:_species.text.trim(), health:100,
        location:_location.text.trim().isEmpty ? 'Não informado' : _location.text.trim(),
        nextTask:'Avaliar necessidades de rega', overdueDays:0, imagePath:photo,
        environment:_environment == 'Interno' ? PlantEnvironment.indoor : PlantEnvironment.outdoor,
        method:switch (_method) {'Hidroponia'=>GrowingMethod.hydroponic,'Semi-hidroponia'=>GrowingMethod.semiHydroponic,_=>GrowingMethod.soil},
        potSize:_potSize.text.trim(), potType:_pot, substrates:_substrates.toList(), createdAt:DateTime.now());
      await ref.read(plantStoreProvider).add(plant);
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Planta cadastrada e salva neste dispositivo.'))); Navigator.pop(context); }
    } catch(e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Falha ao salvar: $e'))); }
    finally { if (mounted) setState(()=>_saving=false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar:AppBar(title:const Text('Adicionar planta')),
    body:SafeArea(child:Form(key:_form,child:ListView(padding:const EdgeInsets.fromLTRB(18,18,18,32),children:[
      OutlinedButton.icon(onPressed:_photoOptions,icon:const Icon(Icons.add_a_photo),label:Text(_photoPath==null?'Adicionar foto':'Trocar foto')),
      OutlinedButton.icon(onPressed:_identifyWithGemini,icon:const Icon(Icons.auto_awesome),label:const Text('Identificar com Gemini')),
      if (_photoPath!=null) Padding(padding:const EdgeInsets.symmetric(vertical:10),child:ClipRRect(borderRadius:BorderRadius.circular(14),child:Image.file(File(_photoPath!),height:170,fit:BoxFit.cover))),
      TextFormField(controller:_name,decoration:const InputDecoration(labelText:'Nome popular *'),validator:(v)=>v==null||v.trim().isEmpty?'Informe o nome da planta.':null),
      TextFormField(controller:_species,decoration:const InputDecoration(labelText:'Espécie / nome científico')),
      TextFormField(controller:_location,decoration:const InputDecoration(labelText:'Localização')),
      TextFormField(controller:_potSize,decoration:const InputDecoration(labelText:'Tamanho do vaso (ex.: 25 cm)')),
      _dropdown('Ambiente',_environment,['Interno','Externo'],(v)=>setState(()=>_environment=v)),
      _dropdown('Método de cultivo',_method,['Solo','Hidroponia','Semi-hidroponia'],(v)=>setState(()=>_method=v)),
      _dropdown('Tipo de vaso',_pot,['Cerâmica','Plástico','Cimento','Autoirrigável'],(v)=>setState(()=>_pot=v)),
      const SizedBox(height:12),const Text('Substratos',style:TextStyle(fontWeight:FontWeight.bold)),
      Wrap(spacing:6,children:_substrateOptions.map((s)=>FilterChip(label:Text(s),selected:_substrates.contains(s),onSelected:(v)=>setState(()=>v?_substrates.add(s):_substrates.remove(s)))).toList()),
      const SizedBox(height:20),FilledButton.icon(onPressed:_saving?null:_save,icon:_saving?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.save),label:Text(_saving?'Salvando...':'Cadastrar planta')),
    ]))));
  Widget _dropdown(String label,String value,List<String> values,ValueChanged<String> change)=>DropdownButtonFormField<String>(
    value:value,decoration:InputDecoration(labelText:label),items:values.map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v){if(v!=null)change(v);});
}
