import 'package:flutter/material.dart';
import 'dart:math' as math;

// Mock face detection overlay for when real detection fails
class MockFaceDetectionOverlay extends StatefulWidget {
  final Size screenSize;
  final bool showMockFace;

  const MockFaceDetectionOverlay({
    Key? key,
    required this.screenSize,
    this.showMockFace = true,
  }) : super(key: key);

  @override
  _MockFaceDetectionOverlayState createState() =>
      _MockFaceDetectionOverlayState();
}

class _MockFaceDetectionOverlayState extends State<MockFaceDetectionOverlay>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: Duration(seconds: 2),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _animationController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.showMockFace) return SizedBox.shrink();

    return CustomPaint(
      painter: MockFaceDetectionPainter(
        screenSize: widget.screenSize,
        pulseAnimation: _pulseAnimation,
      ),
    );
  }
}

class MockFaceDetectionPainter extends CustomPainter {
  final Size screenSize;
  final Animation<double> pulseAnimation;

  MockFaceDetectionPainter({
    required this.screenSize,
    required this.pulseAnimation,
  }) : super(repaint: pulseAnimation);

  @override
  void paint(Canvas canvas, Size size) {
    final Paint boundingBoxPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = Colors.green.withOpacity(0.8);

    final Paint cornerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..color = Colors.green;

    final Paint centerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = Colors.white.withOpacity(0.5);

    // Mock face bounding box (centered)
    final double faceWidth = size.width * 0.6;
    final double faceHeight = size.height * 0.4;
    final double scale = pulseAnimation.value;

    final Rect mockFaceRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: faceWidth * scale,
      height: faceHeight * scale,
    );

    // Draw bounding box
    canvas.drawRect(mockFaceRect, boundingBoxPaint);

    // Draw corner indicators
    _drawCornerIndicators(canvas, mockFaceRect, Colors.green);

    // Draw center guide
    _drawCenterGuide(canvas, size, centerPaint);

    // Draw mock status
    _drawMockStatus(canvas, size);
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

  void _drawCenterGuide(Canvas canvas, Size size, Paint paint) {
    // Draw center crosshair
    canvas.drawLine(
      Offset(size.width / 2 - 20, size.height / 2),
      Offset(size.width / 2 + 20, size.height / 2),
      paint,
    );
    canvas.drawLine(
      Offset(size.width / 2, size.height / 2 - 20),
      Offset(size.width / 2, size.height / 2 + 20),
      paint,
    );
  }

  void _drawMockStatus(Canvas canvas, Size size) {
    final TextPainter textPainter = TextPainter(
      text: TextSpan(
        text: 'DEMO MODE',
        style: TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          backgroundColor: Colors.orange,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    // Draw background for text
    final Rect textBackground = Rect.fromLTWH(
      size.width / 2 - textPainter.width / 2 - 4,
      50,
      textPainter.width + 8,
      textPainter.height + 4,
    );

    canvas.drawRect(
      textBackground,
      Paint()..color = Colors.orange,
    );

    textPainter.paint(
      canvas,
      Offset(size.width / 2 - textPainter.width / 2, 52),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true;
  }
}
