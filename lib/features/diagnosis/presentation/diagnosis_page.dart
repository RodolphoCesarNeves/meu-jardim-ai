import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
class DiagnosisPage extends StatefulWidget {
  const DiagnosisPage({super.key, this.imagePath});
  final String? imagePath;
  @override
  State<DiagnosisPage> createState() => _DiagnosisPageState();
}
class _DiagnosisPageState extends State<DiagnosisPage> {
  bool _complete = false;
  bool _markers = true;
  String _watering = 'Não tenho certeza';
  final Set<int> _checked = {};
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 650), () { if (mounted) setState(() => _complete = true); });
  }
  Widget _photo() {
    final path = widget.imagePath;
    if (path != null && File(path).existsSync()) return Image.file(File(path), fit: BoxFit.cover, width: double.infinity);
    return const ColoredBox(color: AppColors.moss, child: Center(child: Icon(Icons.local_florist, color: AppColors.emerald, size: 90)));
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_complete ? 'Resultados do diagnóstico' : 'Analisando fotos...')),
    body: !_complete ? ListView(padding: const EdgeInsets.all(20), children: [
      SizedBox(height: 250, child: ClipRRect(borderRadius: BorderRadius.circular(18), child: _photo())),
      const SizedBox(height: 20),
      const Text('Analisando as espécies e suas necessidades de cuidados.', textAlign: TextAlign.center),
      const SizedBox(height: 20), const LinearProgressIndicator(),
      const Text('Etapa visual demonstrativa: IA ainda não conectada.', textAlign: TextAlign.center),
    ]) : ListView(padding: const EdgeInsets.all(18), children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Onde vemos isso', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        TextButton(onPressed: () => setState(() => _markers = !_markers), child: Text(_markers ? 'Ocultar marcações' : 'Mostrar marcações')),
      ]),
      SizedBox(height: 220, child: Stack(children: [
        Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(18), child: _photo())),
        if (_markers) const Positioned(left: 70, top: 55, child: CircleAvatar(backgroundColor: AppColors.danger, child: Text('1'))),
        if (_markers) const Positioned(right: 65, bottom: 40, child: CircleAvatar(backgroundColor: AppColors.danger, child: Text('2'))),
      ])),
      const Text('Resultado demonstrativo; nenhuma inferência real foi executada.', style: TextStyle(color: AppColors.muted, fontSize: 11)),
      const Chip(label: Text('AÇÃO NECESSÁRIA')),
      const Text('Resumo da análise', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const ListTile(leading: Icon(Icons.warning, color: AppColors.amber), title: Text('Possível estresse hídrico ou radicular'), subtitle: Text('Verifique a umidade e as raízes.')),
      const ListTile(leading: Icon(Icons.info, color: AppColors.amber), title: Text('Possível choque ambiental'), subtitle: Text('Revise luz e mudanças recentes.')),
      const Card(color: AppColors.moss, child: ListTile(title: Text('PRÓXIMO PASSO'), subtitle: Text('Inspecionar caule e substrato com cuidado.'))),
      const Text('Quando você regou esta planta pela última vez?'),
      DropdownButtonFormField<String>(value: _watering, items: const ['Hoje','Há 2–3 dias','Há cerca de uma semana','Há mais de uma semana','Não tenho certeza'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _watering = v ?? _watering)),
      const Text('Plano de tratamento', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      _step(0, 'Inspecionar caule e folhas'),
      _step(1, 'Verificar umidade do substrato'),
      _step(2, 'Registrar fotografia de acompanhamento'),
      FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Concluir')),
    ]),
  );
  Widget _step(int id, String label) => CheckboxListTile(value: _checked.contains(id), onChanged: (v) => setState(() => v == true ? _checked.add(id) : _checked.remove(id)), title: Text(label), controlAffinity: ListTileControlAffinity.leading);
}
