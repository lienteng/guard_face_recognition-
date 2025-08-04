import 'package:flutter/material.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import 'package:camera/camera.dart';

class FaceDetectionOverlay extends StatelessWidget {
  final List<Face> faces;
  final Size imageSize;
  final Size screenSize;
  final CameraLensDirection cameraLensDirection;
  final bool showConfidence;
  final bool showLandmarks;

  const FaceDetectionOverlay({
    Key? key,
    required this.faces,
    required this.imageSize,
    required this.screenSize,
    required this.cameraLensDirection,
    this.showConfidence = true,
    this.showLandmarks = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: FaceDetectionPainter(
        faces: faces,
        imageSize: imageSize,
        screenSize: screenSize,
        cameraLensDirection: cameraLensDirection,
        showConfidence: showConfidence,
        showLandmarks: showLandmarks,
      ),
    );
  }
}

class FaceDetectionPainter extends CustomPainter {
  final List<Face> faces;
  final Size imageSize;
  final Size screenSize;
  final CameraLensDirection cameraLensDirection;
  final bool showConfidence;
  final bool showLandmarks;

  FaceDetectionPainter({
    required this.faces,
    required this.imageSize,
    required this.screenSize,
    required this.cameraLensDirection,
    required this.showConfidence,
    required this.showLandmarks,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint boundingBoxPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = Colors.green;

    final Paint confidencePaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.green.withOpacity(0.8);

    final Paint landmarkPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.red;

    final Paint livenessIndicatorPaint = Paint()..style = PaintingStyle.fill;

    for (final Face face in faces) {
      // Calculate scaling factors
      final double scaleX = screenSize.width / imageSize.width;
      final double scaleY = screenSize.height / imageSize.height;

      // Get face bounding box
      final Rect boundingBox = _scaleRect(
        rect: face.boundingBox,
        scaleX: scaleX,
        scaleY: scaleY,
        cameraLensDirection: cameraLensDirection,
        screenSize: screenSize,
      );

      // Determine face quality and color
      final bool isGoodQuality = _isGoodFaceQuality(face);
      final Color boxColor = isGoodQuality ? Colors.green : Colors.orange;

      boundingBoxPaint.color = boxColor;

      // Draw bounding box
      canvas.drawRect(boundingBox, boundingBoxPaint);

      // Draw corner indicators for better visibility
      _drawCornerIndicators(canvas, boundingBox, boxColor);

      // Draw confidence and quality indicators
      if (showConfidence) {
        _drawFaceInfo(canvas, face, boundingBox, isGoodQuality);
      }

      // Draw liveness indicator
      _drawLivenessIndicator(canvas, face, boundingBox);

      // Draw landmarks if enabled
      if (showLandmarks && face.landmarks.isNotEmpty) {
        _drawLandmarks(canvas, face, scaleX, scaleY, landmarkPaint);
      }

      // Draw eye indicators
      _drawEyeIndicators(canvas, face, boundingBox);
    }

    // Draw center guide
    _drawCenterGuide(canvas, size);
  }

  Rect _scaleRect({
    required Rect rect,
    required double scaleX,
    required double scaleY,
    required CameraLensDirection cameraLensDirection,
    required Size screenSize,
  }) {
    double left = rect.left * scaleX;
    double top = rect.top * scaleY;
    double right = rect.right * scaleX;
    double bottom = rect.bottom * scaleY;

    // Mirror for front camera
    if (cameraLensDirection == CameraLensDirection.front) {
      left = screenSize.width - rect.right * scaleX;
      right = screenSize.width - rect.left * scaleX;
    }

    return Rect.fromLTRB(left, top, right, bottom);
  }

  void _drawCornerIndicators(Canvas canvas, Rect boundingBox, Color color) {
    final Paint cornerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..color = color;

    const double cornerLength = 20.0;

    // Top-left corner
    canvas.drawLine(
      Offset(boundingBox.left, boundingBox.top),
      Offset(boundingBox.left + cornerLength, boundingBox.top),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(boundingBox.left, boundingBox.top),
      Offset(boundingBox.left, boundingBox.top + cornerLength),
      cornerPaint,
    );

    // Top-right corner
    canvas.drawLine(
      Offset(boundingBox.right, boundingBox.top),
      Offset(boundingBox.right - cornerLength, boundingBox.top),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(boundingBox.right, boundingBox.top),
      Offset(boundingBox.right, boundingBox.top + cornerLength),
      cornerPaint,
    );

    // Bottom-left corner
    canvas.drawLine(
      Offset(boundingBox.left, boundingBox.bottom),
      Offset(boundingBox.left + cornerLength, boundingBox.bottom),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(boundingBox.left, boundingBox.bottom),
      Offset(boundingBox.left, boundingBox.bottom - cornerLength),
      cornerPaint,
    );

    // Bottom-right corner
    canvas.drawLine(
      Offset(boundingBox.right, boundingBox.bottom),
      Offset(boundingBox.right - cornerLength, boundingBox.bottom),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(boundingBox.right, boundingBox.bottom),
      Offset(boundingBox.right, boundingBox.bottom - cornerLength),
      cornerPaint,
    );
  }

  void _drawFaceInfo(
      Canvas canvas, Face face, Rect boundingBox, bool isGoodQuality) {
    final TextPainter textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    // Face quality indicator
    final String qualityText = isGoodQuality ? 'GOOD QUALITY' : 'POOR QUALITY';
    final Color qualityColor = isGoodQuality ? Colors.green : Colors.orange;

    textPainter.text = TextSpan(
      text: qualityText,
      style: TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.bold,
        backgroundColor: qualityColor,
      ),
    );

    textPainter.layout();

    // Draw background for text
    final Rect textBackground = Rect.fromLTWH(
      boundingBox.left,
      boundingBox.top - 25,
      textPainter.width + 8,
      textPainter.height + 4,
    );

    canvas.drawRect(
      textBackground,
      Paint()..color = qualityColor,
    );

    textPainter.paint(
      canvas,
      Offset(boundingBox.left + 4, boundingBox.top - 23),
    );

    // Face size indicator
    final double faceSize = (boundingBox.width * boundingBox.height) / 10000;
    textPainter.text = TextSpan(
      text: 'Size: ${faceSize.toStringAsFixed(1)}',
      style: TextStyle(
        color: Colors.white,
        fontSize: 10,
        backgroundColor: Colors.black54,
      ),
    );

    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(boundingBox.left, boundingBox.bottom + 5),
    );
  }

  void _drawLivenessIndicator(Canvas canvas, Face face, Rect boundingBox) {
    final double? leftEyeProb = face.leftEyeOpenProbability;
    final double? rightEyeProb = face.rightEyeOpenProbability;

    if (leftEyeProb != null && rightEyeProb != null) {
      final bool isLive = leftEyeProb > 0.5 && rightEyeProb > 0.5;
      final Color livenessColor = isLive ? Colors.green : Colors.red;

      // Draw liveness indicator circle
      canvas.drawCircle(
        Offset(boundingBox.right - 15, boundingBox.top + 15),
        8,
        Paint()..color = livenessColor,
      );

      // Draw liveness text
      final TextPainter livenessText = TextPainter(
        text: TextSpan(
          text: isLive ? 'LIVE' : 'SPOOF',
          style: TextStyle(
            color: Colors.white,
            fontSize: 8,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      livenessText.layout();
      livenessText.paint(
        canvas,
        Offset(boundingBox.right - 35, boundingBox.top + 25),
      );
    }
  }

  void _drawEyeIndicators(Canvas canvas, Face face, Rect boundingBox) {
    final double? leftEyeProb = face.leftEyeOpenProbability;
    final double? rightEyeProb = face.rightEyeOpenProbability;

    if (leftEyeProb != null && rightEyeProb != null) {
      // Left eye indicator
      final Color leftEyeColor = leftEyeProb > 0.5 ? Colors.green : Colors.red;
      canvas.drawCircle(
        Offset(boundingBox.left + 20, boundingBox.top + 15),
        6,
        Paint()..color = leftEyeColor,
      );

      // Right eye indicator
      final Color rightEyeColor =
          rightEyeProb > 0.5 ? Colors.green : Colors.red;
      canvas.drawCircle(
        Offset(boundingBox.left + 35, boundingBox.top + 15),
        6,
        Paint()..color = rightEyeColor,
      );
    }
  }

  void _drawLandmarks(
      Canvas canvas, Face face, double scaleX, double scaleY, Paint paint) {
    for (final landmark in face.landmarks.values) {
      if (landmark == null) continue; // Skip if landmark is null

      final Offset point = Offset(
        landmark.position.x * scaleX,
        landmark.position.y * scaleY,
      );
      canvas.drawCircle(point, 2, paint);
    }
  }

  void _drawCenterGuide(Canvas canvas, Size size) {
    final Paint guidePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = Colors.white.withOpacity(0.5);

    // Draw center crosshair
    canvas.drawLine(
      Offset(size.width / 2 - 20, size.height / 2),
      Offset(size.width / 2 + 20, size.height / 2),
      guidePaint,
    );
    canvas.drawLine(
      Offset(size.width / 2, size.height / 2 - 20),
      Offset(size.width / 2, size.height / 2 + 20),
      guidePaint,
    );

    // Draw ideal face area
    final Rect idealFaceArea = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 0.6,
      height: size.height * 0.4,
    );

    canvas.drawRect(idealFaceArea, guidePaint);
  }

  bool _isGoodFaceQuality(Face face) {
    // Check face size (should be reasonable size)
    final double faceArea = face.boundingBox.width * face.boundingBox.height;
    final bool goodSize = faceArea > 10000; // Minimum face size

    // Check if face is roughly centered
    final double centerX = face.boundingBox.center.dx;
    final double centerY = face.boundingBox.center.dy;
    final bool centered = (centerX > imageSize.width * 0.3 &&
        centerX < imageSize.width * 0.7 &&
        centerY > imageSize.height * 0.3 &&
        centerY < imageSize.height * 0.7);

    // Check head pose (optional - if available)
    final double? headEulerAngleY = face.headEulerAngleY;
    final double? headEulerAngleZ = face.headEulerAngleZ;
    final bool goodPose = (headEulerAngleY != null && headEulerAngleZ != null)
        ? (headEulerAngleY.abs() < 30 && headEulerAngleZ.abs() < 30)
        : true;

    return goodSize && centered && goodPose;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true;
  }
}
