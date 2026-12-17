import 'dart:convert';
import 'dart:io';
import 'package:firebase_ai/firebase_ai.dart';
import '../domain/plant_analysis.dart';

class GeminiPlantAnalyzer {
  GeminiPlantAnalyzer()
      : _model = FirebaseAI.googleAI().generativeModel(
          model: 'gemini-3.8-flash',
          generationConfig: GenerationConfig(
            temperature: 0.2,
            responseMimeType: 'application/json',
          ),
        );

  final GenerativeModel _model;

  Future<PlantAnalysis> analyze({
    required String imagePath,
    String? knownName,
    String? scientificName,
    String? environment,
    String? lastWatering,
    String? observations,
  }) async {
    final file = File(imagePath);
    if (!await file.exists()) {
      throw FileSystemException('A foto selecionada não foi encontrada.', imagePath);
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) throw const FormatException('A foto está vazia.');
    if (bytes.length > 15 * 1024 * 1024) {
      throw const FormatException('A foto é muito grande. Escolha uma imagem de até 15 MB.');
    }

    final mimeType = switch (imagePath.toLowerCase().split('.').last) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' => 'image/heic',
      _ => 'image/jpeg',
    };
    final prompt = '''
Você é um assistente de horticultura. Analise a fotografia e o contexto abaixo.
Responda exclusivamente em JSON válido, sem markdown, com estas chaves:
{
 "commonName": "nome popular provável ou Não identificada",
 "scientificName": "nome científico provável ou Não identificada",
 "identificationConfidence": 0,
 "healthScore": 0,
 "observedSigns": ["sinais realmente visíveis"],
 "possibleIssues": ["hipóteses, nunca afirmar doença sem evidência"],
 "careRecommendations": ["ações prudentes e específicas"],
 "uncertainty": "limitações e o que precisa ser verificado presencialmente"
}
Use números inteiros de 0 a 100 para confiança e saúde. Saúde é apenas estimativa visual, não diagnóstico.
Se a imagem não permitir identificar, use confiança 0 e diga isso. Não invente sintomas.
Não recomende pesticidas ou doses químicas. Não prescreva adubo NPK sem identificação confiável e contexto.
Nome informado: ${knownName ?? 'não informado'}
Nome científico informado: ${scientificName ?? 'não informado'}
Ambiente: ${environment ?? 'não informado'}
Última rega: ${lastWatering ?? 'não informado'}
Observações: ${observations ?? 'não informado'}
''';
    final response = await _model.generateContent([
      Content.multi([
        TextPart(prompt),
        InlineDataPart(mimeType, bytes),
      ]),
    ]);
    final text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw const FormatException('O Gemini não retornou uma análise legível.');
    }
    final decoded = jsonDecode(text) as Map<String, dynamic>;
    return PlantAnalysis.fromJson(decoded);
  }
}
