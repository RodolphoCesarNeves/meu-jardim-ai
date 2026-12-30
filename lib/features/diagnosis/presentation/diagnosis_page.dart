import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../plants/data/plant_providers.dart';
import '../../plants/data/plant_photo_storage.dart';
import '../../plants/domain/plant.dart';
import '../data/gemini_plant_analyzer.dart';
import '../data/plant_analysis_history.dart';
import '../domain/plant_analysis.dart';

class DiagnosisPage extends ConsumerStatefulWidget {
  const DiagnosisPage({super.key, this.imagePath, this.plant});
  final String? imagePath;
  final Plant? plant;

  @override
  ConsumerState<DiagnosisPage> createState() => _DiagnosisPageState();
}

class _DiagnosisPageState extends ConsumerState<DiagnosisPage> {
  String? _imagePath;
  String _watering = 'Não tenho certeza';
  final _observations = TextEditingController();
  bool _analyzing = false;
  String? _error;
  PlantAnalysis? _analysis;
  List<PlantAnalysis> _history = const [];

  @override
  void initState() {
    super.initState();
    _imagePath = widget.imagePath ?? widget.plant?.imagePath;
    _loadHistory();
  }

  @override
  void dispose() {
    _observations.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final id = widget.plant?.id;
    if (id == null) return;
    try {
      final items = await PlantAnalysisHistory().load(id);
      if (mounted) setState(() => _history = items);
    } catch (_) {
      // A falha ao carregar o histórico não impede uma nova avaliação.
    }
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final image = await ImagePicker().pickImage(source: source, imageQuality: 88, maxWidth: 1800);
      if (image != null && mounted) {
        setState(() {
          _imagePath = image.path;
          _analysis = null;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Não foi possível obter a foto: $e');
    }
  }

  Future<void> _photoOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.camera_alt),
            title: const Text('Tirar foto'),
            onTap: () { Navigator.pop(ctx); _pick(ImageSource.camera); },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Escolher da galeria'),
            onTap: () { Navigator.pop(ctx); _pick(ImageSource.gallery); },
          ),
        ]),
      ),
    );
  }

  Future<void> _analyze() async {
    final path = _imagePath;
    if (path == null) {
      setState(() => _error = 'Tire uma foto ou escolha uma imagem antes de analisar.');
      return;
    }
    setState(() { _analyzing = true; _error = null; _analysis = null; });
    try {
      final result = await GeminiPlantAnalyzer().analyze(
        imagePath: path,
        knownName: widget.plant?.name,
        scientificName: widget.plant?.scientificName,
        environment: widget.plant == null ? null : widget.plant!.environment.name,
        lastWatering: _watering,
        observations: _observations.text.trim(),
      );
      if (widget.plant != null) {
        await PlantAnalysisHistory().save(widget.plant!.id, result);
        final current = ref.read(plantStoreProvider).plants.firstWhere(
          (item) => item.id == widget.plant!.id,
          orElse: () => widget.plant!,
        );
        var savedPath = path;
        if (!current.allPhotos.contains(path)) {
          savedPath = await PlantPhotoStorage().persist(path, current.id);
        }
        final updatedPhotos = <String>{...current.photos, savedPath}.toList();
        final existingTitles = current.careTasks.map((task) => task.title.toLowerCase().trim()).toSet();
        final generatedTasks = result.careRecommendations
            .where((item) => item.trim().isNotEmpty && !existingTitles.contains(item.toLowerCase().trim()))
            .toList()
            .asMap()
            .entries
            .map((entry) => PlantCareTask(
              id: '${current.id}_ai_${DateTime.now().microsecondsSinceEpoch}_${entry.key}',
              title: entry.value.trim(),
              intervalDays: 7,
              nextDueAt: DateTime.now(),
              plannedStartAt: DateTime.now(),
              isRecurring: false,
              notes: 'Recomendação gerada pela IA. Edite o planejamento e a frequência conforme a necessidade da planta.',
            ))
            .toList();
        await ref.read(plantStoreProvider).update(current.copyWith(
          health: result.healthScore,
          photos: updatedPhotos,
          imagePath: savedPath,
          careTasks: [...current.careTasks, ...generatedTasks],
          isFruitBearing: result.isFruitBearing,
          fruitingMonths: result.isFruitBearing ? result.fruitingMonths : const [],
          harvestMonths: result.isFruitBearing ? result.harvestMonths : const [],
        ));
      }
      if (mounted) {
        setState(() {
          _analysis = result;
          if (widget.plant != null) _history = [result, ..._history].take(30).toList();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Não foi possível concluir a análise. Detalhe: $e');
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Avaliação da planta')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
        children: [
          const Text('Fotografia da planta', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          if (_imagePath != null && File(_imagePath!).existsSync())
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.file(File(_imagePath!), height: 230, fit: BoxFit.cover),
            )
          else
            Container(
              height: 180,
              decoration: BoxDecoration(color: AppColors.moss, borderRadius: BorderRadius.circular(18)),
              child: const Icon(Icons.local_florist, color: AppColors.emerald, size: 80),
            ),
          OutlinedButton.icon(
            onPressed: _photoOptions,
            icon: const Icon(Icons.add_a_photo),
            label: Text(_imagePath == null ? 'Tirar foto ou escolher da galeria' : 'Trocar foto'),
          ),
          const SizedBox(height: 12),
          const Text('Contexto para a análise', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Quando você regou esta planta pela última vez?'),
          DropdownButtonFormField<String>(
            value: _watering,
            items: const ['Hoje', 'Há 2–3 dias', 'Há cerca de uma semana', 'Há mais de uma semana', 'Não tenho certeza']
                .map((value) => DropdownMenuItem(value: value, child: Text(value)))
                .toList(),
            onChanged: (value) => setState(() => _watering = value ?? _watering),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _observations,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Observações (opcional)',
              hintText: 'Ex.: folhas amareladas, manchas, presença de insetos...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _analyzing ? null : _analyze,
            icon: _analyzing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.auto_awesome),
            label: Text(_analyzing ? 'Analisando imagem...' : 'Analisar com Gemini'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Card(child: ListTile(
              leading: const Icon(Icons.info_outline, color: AppColors.amber),
              title: const Text('Não foi possível analisar'),
              subtitle: Text(_error!),
            )),
          ],
          if (_analysis != null) ...[
            const SizedBox(height: 18),
            _analysisCard(_analysis!),
            if (widget.plant == null) FilledButton.icon(
              onPressed: () => Navigator.pop(context, PlantAnalysisDraft(analysis: _analysis!, imagePath: _imagePath!)),
              icon: const Icon(Icons.check),
              label: const Text('Usar identificação no cadastro'),
            ),
          ],
          if (_history.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text('Histórico de análises', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ..._history.map((item) => ListTile(
              leading: const Icon(Icons.history),
              title: Text('Saúde estimada: ${item.healthScore}%'),
              subtitle: Text('${item.commonName} • confiança: ${item.identificationConfidence}%'),
            )),
          ],
          const SizedBox(height: 12),
          const Text(
            'A avaliação é visual e orientativa. Não substitui exame presencial nem confirmação de doenças por profissional habilitado.',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    ),
  );

  Widget _analysisCard(PlantAnalysis result) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Resultado da análise', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(result.commonName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        Text(result.scientificName, style: const TextStyle(fontStyle: FontStyle.italic)),
        Text('Confiança na identificação: ${result.identificationConfidence}%'),
        const SizedBox(height: 12),
        Row(children: [
          SizedBox(width: 76, height: 76, child: Stack(alignment: Alignment.center, children: [
            CircularProgressIndicator(value: result.healthScore / 100, strokeWidth: 7,
              color: result.healthScore < 35 ? AppColors.danger : result.healthScore < 70 ? AppColors.amber : AppColors.emerald),
            Text('${result.healthScore}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ])),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Saúde visual estimada', style: TextStyle(fontWeight: FontWeight.bold)),
            Text(result.healthScore < 35 ? 'Crítica' : result.healthScore < 70 ? 'Razoável • requer atenção' : 'Saudável',
              style: TextStyle(color: result.healthScore < 35 ? AppColors.danger : result.healthScore < 70 ? AppColors.amber : AppColors.emerald)),
            Text('${result.healthScore}%'),
          ])),
        ]),
        _resultList('Sinais observados', result.observedSigns),
        _resultList('Possíveis problemas (hipóteses)', result.possibleIssues),
        _resultList('Cuidados recomendados', result.careRecommendations),
        const SizedBox(height: 12),
        Text(
          'Planta frutífera: ${result.isFruitBearing ? 'Sim' : 'Não'}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        if (result.isFruitBearing) ...[
          Text('Início da frutificação: ${_formatMonths(result.fruitingMonths)}'),
          Text('Meses de colheita: ${_formatMonths(result.harvestMonths)}'),
        ],
        const SizedBox(height: 8),
        Text(result.uncertainty, style: const TextStyle(color: AppColors.muted)),
      ]),
    ),
  );

  String _formatMonths(List<int> months) {
    const names = ['Jan','Fev','Mar','Abr','Mai','Jun','Jul','Ago','Set','Out','Nov','Dez'];
    return months.isEmpty ? 'Não informado com segurança' : months.map((month) => names[month - 1]).join(', ');
  }

  Widget _resultList(String title, List<String> values) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      if (values.isEmpty) const Text('Nenhuma informação conclusiva retornada.')
      else ...values.map((value) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('•  '),
          Expanded(child: Text(value)),
        ]),
      )),
    ]),
  );
}
