class DiagnosisResult {
  final String diseaseId;
  final String diagnosisId;
  final String diseaseName;
  final double confidence;
  final String imageUrl;
  final String description;
  // Backend business status (ok/not_grape/unknown_disease/error).
  final String status;
  // Optional backend message (not shown directly to users).
  final String message;

  DiagnosisResult({
    required this.diseaseId,
    required this.diagnosisId,
    required this.diseaseName,
    required this.confidence,
    required this.imageUrl,
    required this.description,
    this.status = 'ok',
    this.message = '',
  });
}
