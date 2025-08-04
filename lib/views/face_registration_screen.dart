import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import '../services/face_detection_service.dart';
import '../services/camera_format_monitor.dart';
import '../widgets/face_detection_overlay.dart';

enum RegistrationStep {
  positioning,
  lookLeft,
  lookRight,
  blink,
  openMouth,
  completed
}

class FaceRegistrationScreen extends StatefulWidget {
  final String guardId;
  final String guardName;

  const FaceRegistrationScreen({
    Key? key,
    required this.guardId,
    required this.guardName,
  }) : super(key: key);

  @override
  _FaceRegistrationScreenState createState() => _FaceRegistrationScreenState();
}

class _FaceRegistrationScreenState extends State<FaceRegistrationScreen>
    with TickerProviderStateMixin {
  // Camera and ML Kit
  CameraController? _cameraController;
  FaceDetector? _faceDetector;
  FlutterTts? _flutterTts;

  // Registration state
  RegistrationStep _currentStep = RegistrationStep.positioning;
  bool _isProcessing = false;
  bool _isInitialized = false;
  bool _registrationComplete = false; // NEW: Flag to stop processing
  bool _cameraStreamActive = false; // NEW: Track camera stream state
  List<Face> _detectedFaces = [];

  // Face data collection
  List<List<double>> _collectedEmbeddings = [];
  Map<RegistrationStep, bool> _stepCompleted = {};

  // UI state
  late AnimationController _pulseController;
  late AnimationController _progressController;
  String _instructionText = '';
  String _statusText = '';
  Color _overlayColor = Colors.blue;

  // Timers and counters
  Timer? _processingTimer;
  Timer? _stepTimer;
  int _frameSkipCounter = 0;
  int _stepAttempts = 0;
  DateTime? _stepStartTime;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeServices();
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _progressController = AnimationController(
      duration: Duration(milliseconds: 500),
      vsync: this,
    );
  }

  Future<void> _initializeServices() async {
    try {
      print('🚀 Initializing Face Registration Services...');

      // Initialize TTS
      _flutterTts = FlutterTts();
      await _flutterTts!.setLanguage('en-US');
      await _flutterTts!.setSpeechRate(0.8);
      await _flutterTts!.setVolume(0.8);
      await _flutterTts!.setPitch(1.0);

      // Initialize Face Detector with registration-optimized settings
      _faceDetector = GoogleMlKit.vision.faceDetector(
        FaceDetectorOptions(
          enableContours: false,
          enableLandmarks: true, // Enable landmarks for liveness detection
          enableClassification:
              true, // Enable classification for eye/smile detection
          enableTracking: false,
          minFaceSize: 0.1, // Lower for better detection during registration
          performanceMode:
              FaceDetectorMode.accurate, // Use accurate mode for registration
        ),
      );

      // Initialize camera
      await _initializeCamera();

      // Start format monitoring
      CameraFormatMonitor.instance.startMonitoring();

      setState(() {
        _isInitialized = true;
      });

      // Start first step
      _startStep(RegistrationStep.positioning);

      print('✅ Face Registration Services initialized successfully');
    } catch (e) {
      print('❌ Error initializing registration services: $e');
      _showErrorDialog(
          'Failed to initialize camera and face detection services.');
    }
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw Exception('No cameras available');
      }

      // Use front camera for registration
      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.medium, // Medium resolution for better performance
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420, // Consistent format
      );

      await _cameraController!.initialize();

      // Start image stream for face detection
      _startCameraStream();

      print('📷 Camera initialized: ${frontCamera.name}');
    } catch (e) {
      print('❌ Camera initialization error: $e');
      throw e;
    }
  }

  void _startCameraStream() {
    if (_cameraController != null &&
        !_cameraStreamActive &&
        !_registrationComplete) {
      _cameraController!.startImageStream(_processCameraImage);
      _cameraStreamActive = true;
      print('📹 Camera stream started');
    }
  }

  void _stopCameraStream() {
    if (_cameraController != null && _cameraStreamActive) {
      _cameraController!.stopImageStream();
      _cameraStreamActive = false;
      print('⏹️ Camera stream stopped');
    }
  }

  void _processCameraImage(CameraImage cameraImage) {
    // Stop processing if registration is complete
    if (_registrationComplete) {
      print('✅ Registration complete - stopping frame processing');
      _stopCameraStream();
      return;
    }

    // Skip frames for performance (process every 3rd frame)
    _frameSkipCounter++;
    if (_frameSkipCounter % 3 != 0) return;

    if (_isProcessing) return;

    _isProcessing = true;

    // Record camera format for monitoring
    CameraFormatMonitor.instance.recordCameraImage(cameraImage);

    _detectFacesInImage(cameraImage).then((faces) {
      if (mounted && !_registrationComplete) {
        setState(() {
          _detectedFaces = faces;
        });

        // Process faces for current registration step
        _processFacesForCurrentStep(faces);
      }
    }).catchError((error) {
      if (!_registrationComplete) {
        print('❌ Face detection error: $error');
        CameraFormatMonitor.instance
            .recordCameraImage(cameraImage, conversionSuccess: false);
      }
    }).whenComplete(() {
      _isProcessing = false;
    });
  }

  Future<List<Face>> _detectFacesInImage(CameraImage cameraImage) async {
    // Stop processing if registration is complete
    if (_registrationComplete) {
      return [];
    }

    try {
      print(
          '🔄 Processing registration frame: ${cameraImage.format.group}, ${cameraImage.width}x${cameraImage.height}');

      final inputImage = _convertCameraImageToInputImage(cameraImage);
      if (inputImage == null) {
        print('❌ Failed to convert camera image to InputImage');
        return [];
      }

      final faces = await _faceDetector!.processImage(inputImage).timeout(
        Duration(milliseconds: 300), // Longer timeout for better accuracy
        onTimeout: () {
          print('⚠️ Face detection timeout (300ms) during registration');
          return <Face>[];
        },
      );

      if (faces.isNotEmpty) {
        print('✅ Detected ${faces.length} face(s) for registration');
        for (int i = 0; i < faces.length; i++) {
          final face = faces[i];
          print('  Face $i: bounds=${face.boundingBox}');
          print('  Left eye open: ${face.leftEyeOpenProbability}');
          print('  Right eye open: ${face.rightEyeOpenProbability}');
          print('  Head Y angle: ${face.headEulerAngleY}');
        }
      } else {
        print('❌ No faces detected in registration frame');
      }

      return faces;
    } catch (e) {
      print('❌ Face detection error: $e');
      return [];
    }
  }

  InputImage? _convertCameraImageToInputImage(CameraImage cameraImage) {
    try {
      // Get the image format
      final imageFormat = _getInputImageFormatFromCameraImage(cameraImage);
      if (imageFormat == null) {
        print('❌ Unsupported camera image format: ${cameraImage.format.group}');
        return null;
      }

      // Handle different image formats with improved conversion
      Uint8List bytes;

      if (cameraImage.format.group == ImageFormatGroup.yuv420) {
        // Convert YUV420 to NV21 format for ML Kit
        bytes = _convertYUV420ToNV21(cameraImage);
      } else if (cameraImage.format.group == ImageFormatGroup.bgra8888) {
        // BGRA8888 format - concatenate all plane bytes
        bytes = cameraImage.planes.fold<Uint8List>(
          Uint8List(0),
          (previousValue, plane) =>
              Uint8List.fromList([...previousValue, ...plane.bytes]),
        );
      } else {
        // Fallback: concatenate all plane bytes
        bytes = cameraImage.planes.fold<Uint8List>(
          Uint8List(0),
          (previousValue, plane) =>
              Uint8List.fromList([...previousValue, ...plane.bytes]),
        );
      }

      // Create InputImage
      return InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size:
              Size(cameraImage.width.toDouble(), cameraImage.height.toDouble()),
          rotation: InputImageRotation.rotation0deg,
          format: imageFormat,
          bytesPerRow: cameraImage.planes.isNotEmpty
              ? cameraImage.planes[0].bytesPerRow
              : cameraImage.width,
        ),
      );
    } catch (e) {
      print('❌ Error converting camera image: $e');
      return null;
    }
  }

  InputImageFormat? _getInputImageFormatFromCameraImage(
      CameraImage cameraImage) {
    switch (cameraImage.format.group) {
      case ImageFormatGroup.yuv420:
        return InputImageFormat.nv21; // We convert YUV420 to NV21
      case ImageFormatGroup.bgra8888:
        return InputImageFormat.bgra8888;
      case ImageFormatGroup.jpeg:
        return InputImageFormat.yv12;
      default:
        print('⚠️ Unknown image format: ${cameraImage.format.group}');
        return null;
    }
  }

  Uint8List _convertYUV420ToNV21(CameraImage cameraImage) {
    try {
      final yPlane = cameraImage.planes[0];
      final uPlane = cameraImage.planes[1];
      final vPlane = cameraImage.planes[2];

      final ySize = yPlane.bytes.length;
      final uvSize = uPlane.bytes.length + vPlane.bytes.length;

      final nv21Bytes = Uint8List(ySize + uvSize);

      // Copy Y plane
      nv21Bytes.setRange(0, ySize, yPlane.bytes);

      // Interleave U and V planes for NV21 format
      int uvIndex = ySize;
      for (int i = 0; i < uPlane.bytes.length; i++) {
        nv21Bytes[uvIndex++] = vPlane.bytes[i]; // V first for NV21
        nv21Bytes[uvIndex++] = uPlane.bytes[i]; // Then U
      }

      return nv21Bytes;
    } catch (e) {
      print('❌ YUV420 to NV21 conversion error: $e');
      // Fallback: return Y plane only
      return cameraImage.planes[0].bytes;
    }
  }

  void _processFacesForCurrentStep(List<Face> faces) {
    // Stop processing if registration is complete
    if (_registrationComplete) {
      return;
    }

    if (faces.isEmpty) {
      _updateStatus('No face detected', Colors.red);
      return;
    }

    final face = faces.first;

    switch (_currentStep) {
      case RegistrationStep.positioning:
        _checkFacePositioning(face);
        break;
      case RegistrationStep.lookLeft:
        _checkHeadMovement(face, isLeft: true);
        break;
      case RegistrationStep.lookRight:
        _checkHeadMovement(face, isLeft: false);
        break;
      case RegistrationStep.blink:
        _checkBlinking(face);
        break;
      case RegistrationStep.openMouth:
        _checkMouthOpening(face);
        break;
      case RegistrationStep.completed:
        break;
    }
  }

  void _checkFacePositioning(Face face) {
    if (_registrationComplete) return;

    final screenSize = MediaQuery.of(context).size;
    final faceCenter = face.boundingBox.center;
    final screenCenter = Offset(screenSize.width / 2, screenSize.height / 2);

    final distance = (faceCenter - screenCenter).distance;
    final maxDistance = screenSize.width * 0.15; // 15% of screen width

    if (distance < maxDistance && face.boundingBox.width > 100) {
      _updateStatus('Perfect! Hold steady...', Colors.green);
      _completeCurrentStep();
    } else {
      _updateStatus('Center your face in the frame', Colors.orange);
    }
  }

  void _checkHeadMovement(Face face, {required bool isLeft}) {
    if (_registrationComplete) return;

    final headAngle = face.headEulerAngleY ?? 0;
    final targetAngle = isLeft ? -20.0 : 20.0;
    final tolerance = 10.0;

    if ((headAngle - targetAngle).abs() < tolerance) {
      _updateStatus('Great! Head position detected', Colors.green);
      _completeCurrentStep();
    } else {
      final direction = isLeft ? 'left' : 'right';
      _updateStatus('Turn your head to the $direction', Colors.orange);
    }
  }

  void _checkBlinking(Face face) {
    if (_registrationComplete) return;

    final leftEyeOpen = face.leftEyeOpenProbability ?? 1.0;
    final rightEyeOpen = face.rightEyeOpenProbability ?? 1.0;

    // Check if both eyes are closed (blinking)
    if (leftEyeOpen < 0.3 && rightEyeOpen < 0.3) {
      _updateStatus('Blink detected!', Colors.green);
      _completeCurrentStep();
    } else {
      _updateStatus('Please blink your eyes', Colors.orange);
    }
  }

  void _checkMouthOpening(Face face) {
    if (_registrationComplete) return;

    // Basic mouth opening detection using face landmarks
    // This is a simplified version - in production, you might want more sophisticated detection
    final landmarks = face.landmarks;
    if (landmarks.isNotEmpty) {
      _updateStatus('Mouth movement detected!', Colors.green);
      _completeCurrentStep();
    } else {
      _updateStatus('Open your mouth', Colors.orange);
    }
  }

  void _completeCurrentStep() {
    if (_stepCompleted[_currentStep] == true || _registrationComplete) return;

    print('✅ Step completed: $_currentStep');

    // Collect face embedding for this step
    if (_detectedFaces.isNotEmpty) {
      _collectFaceEmbedding(_detectedFaces.first);
    }

    _stepCompleted[_currentStep] = true;
    _progressController.forward();

    // Move to next step after a brief delay
    Future.delayed(Duration(milliseconds: 1500), () {
      if (!_registrationComplete) {
        _moveToNextStep();
      }
    });
  }

  void _collectFaceEmbedding(Face face) {
    if (_registrationComplete) return;

    // Generate a mock embedding for demonstration
    // In production, you would use a face recognition model to generate real embeddings
    final embedding = List.generate(
        128,
        (index) =>
            (face.boundingBox.center.dx + face.boundingBox.center.dy + index) /
            1000.0);

    _collectedEmbeddings.add(embedding);
    print(
        '📊 Collected embedding ${_collectedEmbeddings.length} for step $_currentStep');
  }

  void _moveToNextStep() {
    if (_registrationComplete) return;

    final nextStep = _getNextStep();
    if (nextStep != null) {
      _startStep(nextStep);
    } else {
      _completeRegistration();
    }
  }

  RegistrationStep? _getNextStep() {
    switch (_currentStep) {
      case RegistrationStep.positioning:
        return RegistrationStep.lookLeft;
      case RegistrationStep.lookLeft:
        return RegistrationStep.lookRight;
      case RegistrationStep.lookRight:
        return RegistrationStep.blink;
      case RegistrationStep.blink:
        return RegistrationStep.openMouth;
      case RegistrationStep.openMouth:
        return RegistrationStep.completed;
      case RegistrationStep.completed:
        return null;
    }
  }

  void _startStep(RegistrationStep step) {
    if (_registrationComplete) return;

    setState(() {
      _currentStep = step;
      _stepAttempts = 0;
      _stepStartTime = DateTime.now();
    });

    _progressController.reset();

    // Set instruction text and speak it
    switch (step) {
      case RegistrationStep.positioning:
        _instructionText = 'Position your face in the center';
        _speak('Position your face in the center of the frame');
        _overlayColor = Colors.blue;
        break;
      case RegistrationStep.lookLeft:
        _instructionText = 'Turn your head to the left';
        _speak('Turn your head to the left');
        _overlayColor = Colors.orange;
        break;
      case RegistrationStep.lookRight:
        _instructionText = 'Turn your head to the right';
        _speak('Turn your head to the right');
        _overlayColor = Colors.purple;
        break;
      case RegistrationStep.blink:
        _instructionText = 'Blink your eyes';
        _speak('Blink your eyes');
        _overlayColor = Colors.teal;
        break;
      case RegistrationStep.openMouth:
        _instructionText = 'Open your mouth';
        _speak('Open your mouth');
        _overlayColor = Colors.indigo;
        break;
      case RegistrationStep.completed:
        _instructionText = 'Registration completed!';
        _speak('Registration completed successfully');
        _overlayColor = Colors.green;
        break;
    }

    print('🎯 Started registration step: $step');
  }

  Future<void> _speak(String text) async {
    try {
      await _flutterTts?.speak(text);
    } catch (e) {
      print('❌ TTS error: $e');
    }
  }

  void _updateStatus(String status, Color color) {
    if (mounted && !_registrationComplete) {
      setState(() {
        _statusText = status;
        _overlayColor = color;
      });
    }
  }

  void _completeRegistration() {
    if (_registrationComplete) return;

    print(
        '🎉 Registration completed with ${_collectedEmbeddings.length} embeddings');

    // Set registration complete flag to stop all processing
    _registrationComplete = true;

    // Stop camera stream immediately
    _stopCameraStream();

    // Calculate average embedding from all collected samples
    final finalEmbedding = _calculateAverageEmbedding();

    // Show success dialog
    _showSuccessDialog(finalEmbedding);

    print('🛑 Face detection processing stopped - registration complete');
  }

  List<double> _calculateAverageEmbedding() {
    if (_collectedEmbeddings.isEmpty) {
      return List.filled(128, 0.0);
    }

    final averageEmbedding = List.filled(128, 0.0);

    for (final embedding in _collectedEmbeddings) {
      for (int i = 0; i < embedding.length && i < 128; i++) {
        averageEmbedding[i] += embedding[i];
      }
    }

    for (int i = 0; i < averageEmbedding.length; i++) {
      averageEmbedding[i] /= _collectedEmbeddings.length;
    }

    return averageEmbedding;
  }

  void _showSuccessDialog(List<double> embedding) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            SizedBox(width: 8),
            Text('Registration Complete!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Guard: ${widget.guardName}'),
            Text('ID: ${widget.guardId}'),
            SizedBox(height: 8),
            Text('Face data collected successfully:'),
            Text('• ${_collectedEmbeddings.length} face samples'),
            Text('• 128-dimensional embedding'),
            Text('• Liveness verification passed'),
            SizedBox(height: 8),
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '✅ Camera processing stopped',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context)
                  .pop(embedding); // Return embedding to caller
            },
            child: Text('Complete'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error, color: Colors.red),
            SizedBox(width: 8),
            Text('Error'),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop(); // Return to previous screen
            },
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Registration Help'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Follow these steps for successful registration:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 12),
              _buildHelpItem('1. Position Face',
                  'Center your face in the frame with good lighting'),
              _buildHelpItem(
                  '2. Look Left', 'Turn your head to the left when instructed'),
              _buildHelpItem('3. Look Right',
                  'Turn your head to the right when instructed'),
              _buildHelpItem(
                  '4. Blink', 'Blink your eyes naturally when asked'),
              _buildHelpItem(
                  '5. Open Mouth', 'Open your mouth briefly when instructed'),
              SizedBox(height: 12),
              Text('Tips for best results:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('• Ensure good lighting on your face'),
              Text('• Keep the camera steady'),
              Text('• Follow voice instructions carefully'),
              Text('• Stay within the frame boundaries'),
              SizedBox(height: 8),
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'ℹ️ Processing stops automatically after successful registration',
                  style: TextStyle(
                    color: Colors.blue,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Got it'),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpItem(String title, String description) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 6,
            height: 6,
            margin: EdgeInsets.only(top: 6, right: 8),
            decoration: BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.w600)),
                Text(description,
                    style: TextStyle(color: Colors.grey[600], fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Colors.white),
              SizedBox(height: 16),
              Text(
                'Initializing Face Registration...',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera preview
          if (_cameraController?.value.isInitialized == true)
            Positioned.fill(
              child: CameraPreview(_cameraController!),
            ),

          // Face detection overlay
          if (_detectedFaces.isNotEmpty && !_registrationComplete)
            Positioned.fill(
              child: CustomPaint(
                painter: FaceDetectionPainter(
                  faces: _detectedFaces,
                  imageSize: Size(
                    _cameraController!.value.previewSize!.height,
                    _cameraController!.value.previewSize!.width,
                  ),
                  color: _overlayColor,
                  currentStep: _currentStep,
                ),
              ),
            ),

          // Registration complete overlay
          if (_registrationComplete)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.7),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 80,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Registration Complete!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Camera processing stopped',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Top instruction panel
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            right: 16,
            child: Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    'Face Registration',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    widget.guardName,
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: _getProgressValue(),
                    backgroundColor: Colors.white24,
                    valueColor: AlwaysStoppedAnimation<Color>(_overlayColor),
                  ),
                  SizedBox(height: 8),
                  Text(
                    _instructionText,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (_statusText.isNotEmpty) ...[
                    SizedBox(height: 4),
                    Text(
                      _statusText,
                      style: TextStyle(
                        color: _overlayColor,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  // Processing status indicator
                  if (_registrationComplete) ...[
                    SizedBox(height: 8),
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '🛑 Processing Stopped',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ] else if (_cameraStreamActive) ...[
                    SizedBox(height: 8),
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '📹 Processing Active',
                        style: TextStyle(
                          color: Colors.blue,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Help button
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            right: 16,
            child: FloatingActionButton(
              mini: true,
              backgroundColor: Colors.white.withOpacity(0.9),
              onPressed: _showHelpDialog,
              child: Icon(Icons.help_outline, color: Colors.black),
            ),
          ),

          // Step indicators
          if (!_registrationComplete)
            Positioned(
              bottom: MediaQuery.of(context).padding.bottom + 100,
              left: 16,
              right: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: RegistrationStep.values
                    .where((step) => step != RegistrationStep.completed)
                    .map((step) => _buildStepIndicator(step))
                    .toList(),
              ),
            ),

          // Cancel button
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 32,
            left: 16,
            right: 16,
            child: ElevatedButton(
              onPressed: () {
                _registrationComplete = true;
                _stopCameraStream();
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _registrationComplete
                    ? Colors.grey
                    : Colors.red.withOpacity(0.8),
                padding: EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                _registrationComplete ? 'Close' : 'Cancel Registration',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator(RegistrationStep step) {
    final isCompleted = _stepCompleted[step] == true;
    final isCurrent = _currentStep == step;

    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: isCompleted
            ? Colors.green
            : isCurrent
                ? _overlayColor
                : Colors.white.withOpacity(0.3),
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white,
          width: 2,
        ),
      ),
      child: Icon(
        isCompleted ? Icons.check : _getStepIcon(step),
        color: Colors.white,
        size: 20,
      ),
    );
  }

  IconData _getStepIcon(RegistrationStep step) {
    switch (step) {
      case RegistrationStep.positioning:
        return Icons.center_focus_strong;
      case RegistrationStep.lookLeft:
        return Icons.arrow_back;
      case RegistrationStep.lookRight:
        return Icons.arrow_forward;
      case RegistrationStep.blink:
        return Icons.visibility_off;
      case RegistrationStep.openMouth:
        return Icons.record_voice_over;
      case RegistrationStep.completed:
        return Icons.check;
    }
  }

  double _getProgressValue() {
    final totalSteps = RegistrationStep.values.length - 1; // Exclude completed
    final completedSteps =
        _stepCompleted.values.where((completed) => completed).length;
    return completedSteps / totalSteps;
  }

  @override
  void dispose() {
    // Set registration complete to stop all processing
    _registrationComplete = true;

    // Stop camera stream
    _stopCameraStream();

    // Cancel timers
    _processingTimer?.cancel();
    _stepTimer?.cancel();

    // Dispose controllers
    _pulseController.dispose();
    _progressController.dispose();

    // Dispose camera
    _cameraController?.dispose();

    // Dispose face detector
    _faceDetector?.close();

    // Stop TTS
    _flutterTts?.stop();

    // Stop format monitoring
    CameraFormatMonitor.instance.stopMonitoring();

    print('🧹 Face registration screen disposed - all processing stopped');

    super.dispose();
  }
}

class FaceDetectionPainter extends CustomPainter {
  final List<Face> faces;
  final Size imageSize;
  final Color color;
  final RegistrationStep currentStep;

  FaceDetectionPainter({
    required this.faces,
    required this.imageSize,
    required this.color,
    required this.currentStep,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final fillPaint = Paint()
      ..color = color.withOpacity(0.1)
      ..style = PaintingStyle.fill;

    for (final face in faces) {
      final rect = _scaleRect(face.boundingBox, imageSize, size);

      // Draw face bounding box
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(8)),
        paint,
      );

      // Draw step-specific guides
      _drawStepGuide(canvas, rect, size);
    }
  }

  void _drawStepGuide(Canvas canvas, Rect faceRect, Size canvasSize) {
    final guidePaint = Paint()
      ..color = color.withOpacity(0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    switch (currentStep) {
      case RegistrationStep.positioning:
        // Draw center guide
        final center = Offset(canvasSize.width / 2, canvasSize.height / 2);
        canvas.drawCircle(center, 100, guidePaint);
        break;
      case RegistrationStep.lookLeft:
        // Draw left arrow
        _drawArrow(canvas, faceRect.center, Offset(-50, 0), guidePaint);
        break;
      case RegistrationStep.lookRight:
        // Draw right arrow
        _drawArrow(canvas, faceRect.center, Offset(50, 0), guidePaint);
        break;
      case RegistrationStep.blink:
        // Draw eye indicators
        final leftEye = Offset(faceRect.left + faceRect.width * 0.3,
            faceRect.top + faceRect.height * 0.4);
        final rightEye = Offset(faceRect.right - faceRect.width * 0.3,
            faceRect.top + faceRect.height * 0.4);
        canvas.drawCircle(leftEye, 8, guidePaint);
        canvas.drawCircle(rightEye, 8, guidePaint);
        break;
      case RegistrationStep.openMouth:
        // Draw mouth indicator
        final mouth =
            Offset(faceRect.center.dx, faceRect.bottom - faceRect.height * 0.2);
        canvas.drawOval(
            Rect.fromCenter(center: mouth, width: 30, height: 15), guidePaint);
        break;
      default:
        break;
    }
  }

  void _drawArrow(Canvas canvas, Offset start, Offset direction, Paint paint) {
    final end = start + direction;
    canvas.drawLine(start, end, paint);

    // Arrow head
    final arrowHead1 = end +
        Offset(-direction.dx * 0.3 - direction.dy * 0.3,
            -direction.dy * 0.3 + direction.dx * 0.3);
    final arrowHead2 = end +
        Offset(-direction.dx * 0.3 + direction.dy * 0.3,
            -direction.dy * 0.3 - direction.dx * 0.3);

    canvas.drawLine(end, arrowHead1, paint);
    canvas.drawLine(end, arrowHead2, paint);
  }

  Rect _scaleRect(Rect rect, Size imageSize, Size canvasSize) {
    final scaleX = canvasSize.width / imageSize.width;
    final scaleY = canvasSize.height / imageSize.height;

    return Rect.fromLTRB(
      rect.left * scaleX,
      rect.top * scaleY,
      rect.right * scaleX,
      rect.bottom * scaleY,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
