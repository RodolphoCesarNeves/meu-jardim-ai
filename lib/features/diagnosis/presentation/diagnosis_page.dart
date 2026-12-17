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
  bool _markers = true;
  String _watering = 'Não tenho certeza';
  final Set<int> _checked = {};

  Widget _photo() {
    final path = widget.imagePath;
    if (path != null && File(path).existsSync()) {
      return Image.file(File(path), fit: BoxFit.cover, width: double.infinity);
    }
    return const ColoredBox(
      color: AppColors.moss,
      child: Center(child: Icon(Icons.local_florist, color: AppColors.emerald, size: 90)),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Avaliação da planta')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 32), children: [
      const Text('Fotografia selecionada', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      SizedBox(
        height: 230,
        child: Stack(children: [
          Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(18), child: _photo())),
          if (_markers) const Positioned(left: 70, top: 55, child: CircleAvatar(backgroundColor: AppColors.amber, child: Text('1'))),
          if (_markers) const Positioned(right: 65, bottom: 40, child: CircleAvatar(backgroundColor: AppColors.amber, child: Text('2'))),
        ]),
      ),
      TextButton(
        onPressed: () => setState(() => _markers = !_markers),
        child: Text(_markers ? 'Ocultar marcações ilustrativas' : 'Mostrar marcações ilustrativas'),
      ),
      const Card(
        child: ListTile(
          leading: Icon(Icons.info_outline, color: AppColors.amber),
          title: Text('Análise por IA ainda não disponível'),
          subtitle: Text('Esta versão não enviou a foto para um modelo de visão. Não há identificação de espécie nem diagnóstico de doença. As marcações são apenas exemplos visuais.'),
        ),
      ),
      const Text('Contexto para uma avaliação futura', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text('Quando você regou esta planta pela última vez?'),
      DropdownButtonFormField<String>(
        value: _watering,
        items: const ['Hoje', 'Há 2–3 dias', 'Há cerca de uma semana', 'Há mais de uma semana', 'Não tenho certeza']
            .map((value) => DropdownMenuItem(value: value, child: Text(value)))
            .toList(),
        onChanged: (value) => setState(() => _watering = value ?? _watering),
      ),
      const SizedBox(height: 16),
      const Text('Checklist de observação', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const Text('Registre observações visuais antes de aplicar qualquer tratamento.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
      _step(0, 'Verificar se o substrato está seco ou encharcado'),
      _step(1, 'Observar manchas, pragas ou danos nas folhas'),
      _step(2, 'Inspecionar caule e drenagem do vaso'),
      FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Concluir observação')),
    ])),
  );

  Widget _step(int id, String label) => CheckboxListTile(
    value: _checked.contains(id),
    onChanged: (value) => setState(() => value == true ? _checked.add(id) : _checked.remove(id)),
    title: Text(label),
    controlAffinity: ListTileControlAffinity.leading,
  );
}
