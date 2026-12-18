import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meu_jardim_ai/features/diagnosis/data/gemini_plant_analyzer.dart';

void main() {
  late Directory temp;
  late File image;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('plant-ai-test');
    image = File('${temp.path}/plant.jpg');
    await image.writeAsBytes([1, 2, 3, 4]);
  });

  tearDown(() async => temp.delete(recursive: true));

  test('sends image and parses a successful analysis', () async {
    late Map<String, dynamic> sent;
    final client = MockClient((request) async {
      sent = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(jsonEncode({
        'data': {
          'commonName': 'Jiboia',
          'scientificName': 'Epipremnum aureum',
          'identificationConfidence': 90,
          'healthScore': 80,
          'observedSigns': ['Folhas verdes'],
          'possibleIssues': [],
          'careRecommendations': ['Luz indireta'],
          'uncertainty': 'Avaliação visual.',
        }
      }), 200);
    });
    final analyzer = GeminiPlantAnalyzer(
      baseUrl: 'https://example.workers.dev',
      client: client,
    );
    final result = await analyzer.analyze(
      imagePath: image.path,
      lastWatering: 'Hoje',
    );
    expect(result.commonName, 'Jiboia');
    expect(result.healthScore, 80);
    expect(sent['mimeType'], 'image/jpeg');
    expect(base64Decode(sent['imageBase64']), [1, 2, 3, 4]);
    expect(sent['lastWatering'], 'Hoje');
    client.close();
  });

  test('reports provider quota errors clearly', () async {
    final client = MockClient((_) async => http.Response(
          jsonEncode({
            'error': {'code': 'AI_QUOTA', 'message': 'A cota acabou.'}
          }),
          429,
        ));
    final analyzer = GeminiPlantAnalyzer(
      baseUrl: 'https://example.workers.dev',
      client: client,
    );
    await expectLater(
      analyzer.analyze(imagePath: image.path),
      throwsA(isA<PlantAiException>().having(
        (e) => e.message,
        'message',
        'A cota acabou.',
      )),
    );
    client.close();
  });

  test('explains when the HTTP connection is interrupted', () async {
    final client = MockClient((_) async {
      throw http.ClientException('connection closed');
    });
    final analyzer = GeminiPlantAnalyzer(
      baseUrl: 'https://example.workers.dev',
      client: client,
    );
    await expectLater(
      analyzer.analyze(imagePath: image.path),
      throwsA(isA<PlantAiException>().having(
        (e) => e.message,
        'message',
        contains('conexão HTTP'),
      )),
    );
    client.close();
  });

  test('reports request timeout separately from connection errors', () async {
    final client = MockClient((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 80));
      return http.Response('{}', 200);
    });
    final analyzer = GeminiPlantAnalyzer(
      baseUrl: 'https://example.workers.dev',
      client: client,
      requestTimeout: const Duration(milliseconds: 10),
    );
    await expectLater(
      analyzer.analyze(imagePath: image.path),
      throwsA(isA<PlantAiException>().having(
        (e) => e.message,
        'message',
        contains('tempo limite'),
      )),
    );
    client.close();
  });

  test('requires a configured API URL', () async {
    final analyzer = GeminiPlantAnalyzer(baseUrl: '');
    await expectLater(
      analyzer.analyze(imagePath: image.path),
      throwsA(isA<PlantAiException>()),
    );
    analyzer.close();
  });
}
