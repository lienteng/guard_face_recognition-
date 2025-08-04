import 'package:flutter/material.dart';
import 'package:google_ml_kit/google_ml_kit.dart';

class FaceDetectionStatus extends StatelessWidget {
  final List<Face> faces;
  final bool isProcessing;

  const FaceDetectionStatus({
    Key? key,
    required this.faces,
    required this.isProcessing,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.all(16),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _getStatusIcon(),
                color: _getStatusColor(),
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                _getStatusText(),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (faces.isNotEmpty) ...[
            SizedBox(height: 8),
            Text(
              _getFaceDetails(),
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  IconData _getStatusIcon() {
    if (isProcessing) return Icons.hourglass_empty;
    if (faces.isEmpty) return Icons.face_retouching_off;
    if (faces.length == 1) return Icons.face;
    return Icons.groups;
  }

  Color _getStatusColor() {
    if (isProcessing) return Colors.orange;
    if (faces.isEmpty) return Colors.red;
    if (faces.length == 1) return Colors.green;
    return Colors.yellow;
  }

  String _getStatusText() {
    if (isProcessing) return 'Processing...';
    if (faces.isEmpty) return 'No Face Detected';
    if (faces.length == 1) return 'Face Detected';
    return '${faces.length} Faces Detected';
  }

  String _getFaceDetails() {
    if (faces.isEmpty) return '';

    final Face face = faces.first;
    final List<String> details = [];

    // Face quality
    final bool isGoodQuality = _isGoodFaceQuality(face);
    details.add('Quality: ${isGoodQuality ? "Good" : "Poor"}');

    // Liveness
    final double? leftEye = face.leftEyeOpenProbability;
    final double? rightEye = face.rightEyeOpenProbability;
    if (leftEye != null && rightEye != null) {
      final bool isLive = leftEye > 0.5 && rightEye > 0.5;
      details.add('Liveness: ${isLive ? "Live" : "Spoof"}');
    }

    // Face size
    final double faceArea = face.boundingBox.width * face.boundingBox.height;
    details.add('Size: ${(faceArea / 1000).toStringAsFixed(0)}k');

    return details.join(' • ');
  }

  bool _isGoodFaceQuality(Face face) {
    final double faceArea = face.boundingBox.width * face.boundingBox.height;
    return faceArea > 10000;
  }
}
