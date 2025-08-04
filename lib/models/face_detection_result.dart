class FaceDetectionResult {
  final List<double> embedding;
  final bool livenessDetected;
  final double? confidence;
  final String? error;
  final Map<String, dynamic>? metadata;

  FaceDetectionResult({
    required this.embedding,
    required this.livenessDetected,
    this.confidence,
    this.error,
    this.metadata,
  });

  Map<String, dynamic> toJson() {
    return {
      'embedding': embedding,
      'livenessDetected': livenessDetected,
      'confidence': confidence,
      'error': error,
      'metadata': metadata,
    };
  }

  factory FaceDetectionResult.fromJson(Map<String, dynamic> json) {
    return FaceDetectionResult(
      embedding: List<double>.from(json['embedding'] ?? []),
      livenessDetected: json['livenessDetected'] ?? false,
      confidence: json['confidence']?.toDouble(),
      error: json['error'],
      metadata: json['metadata'],
    );
  }

  @override
  String toString() {
    return 'FaceDetectionResult(embedding: ${embedding.length} dims, liveness: $livenessDetected, confidence: $confidence, error: $error)';
  }
}
