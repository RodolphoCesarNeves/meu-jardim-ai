import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../domain/plant_analysis.dart';

class PlantAiException implements Exception {
  const PlantAiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class GeminiPlantAnalyzer {
  GeminiPlantAnalyzer({String? baseUrl, http.Client? client})
      : _baseUrl = (baseUrl ?? const String.fromEnvironment('PLANT_AI_API_URL')).trim(),
        _client = client ?? http.Client();
  final String _baseUrl;
  final http.Client _client;

  Future<PlantAnalysis> analyze({
    required String imagePath,
    String? knownName,
    String? scientificName,
    String? environment,
    String? lastWatering,
    String? observations,
  }) async {
    if (_baseUrl.isEmpty) {
      throw const PlantAiException('O serviço de análise ainda não foi configurado. Informe a URL da API do Meu Jardim AI.');
    }
    final file = File(imagePath);
    if (!await file.exists()) throw const PlantAiException('A foto selecionada não foi encontrada.');
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) throw const PlantAiException('A foto está vazia.');
    if (bytes.length > 6 * 1024 * 1024) throw const PlantAiException('A foto deve ter no máximo 6 MB. Escolha uma imagem menor.');
    final extension = imagePath.toLowerCase().split('.').last;
    final mimeType = switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    final uri = Uri.parse(_baseUrl.endsWith('/') ? _baseUrl : '$_baseUrl/').resolve('v1/analyze-plant');
    http.Response response;
    try {
      response = await _client.post(uri,
        headers: const {'content-type': 'application/json'},
        body: jsonEncode({
          'imageBase64': base64Encode(bytes), 'mimeType': mimeType,
          'knownName': knownName, 'scientificName': scientificName,
          'environment': environment, 'lastWatering': lastWatering,
          'observations': observations,
        }),
      ).timeout(const Duration(seconds: 65));
    } on SocketException {
      throw const PlantAiException('Sem conexão com a internet. Verifique sua rede e tente novamente.');
    } on HttpException {
      throw const PlantAiException('Não foi possível conectar ao serviço de análise.');
    } on FormatException {
      throw const PlantAiException('O endereço do serviço de análise está inválido.');
    } on Exception {
      throw const PlantAiException('A conexão com a IA foi interrompida. Tente novamente.');
    }
    Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      payload = decoded;
    } on FormatException {
      throw const PlantAiException('O serviço retornou uma resposta inválida. Tente novamente.');
    }
    if (response.statusCode != 200) {
      final error = payload['error'];
      final message = error is Map ? error['message'] : null;
      throw PlantAiException(message is String && message.isNotEmpty
          ? message : 'Não foi possível concluir a análise (HTTP ${response.statusCode}).');
    }
    final data = payload['data'];
    if (data is! Map<String, dynamic>) throw const PlantAiException('A resposta da IA não contém os dados esperados.');
    return PlantAnalysis.fromJson(data);
  }

  void close() => _client.close();
}
