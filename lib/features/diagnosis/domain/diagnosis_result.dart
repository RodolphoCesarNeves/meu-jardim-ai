enum FindingSeverity { info, warning, critical }

class PlantFinding {
  const PlantFinding({
    required this.title,
    required this.description,
    required this.severity,
    required this.x,
    required this.y,
    required this.radius,
  })  : assert(x >= 0 && x <= 1),
        assert(y >= 0 && y <= 1),
        assert(radius > 0 && radius <= 1);

  final String title;
  final String description;
  final FindingSeverity severity;

  /// Normalized coordinates relative to the source image.
  final double x;
  final double y;
  final double radius;
}

class DiagnosisResult {
  const DiagnosisResult({
    required this.species,
    required this.confidence,
    required this.summary,
    required this.findings,
    required this.nextSteps,
    this.isIllustrative = false,
  }) : assert(confidence >= 0 && confidence <= 1);

  final String species;
  final double confidence;
  final String summary;
  final List<PlantFinding> findings;
  final List<String> nextSteps;
  final bool isIllustrative;
}
