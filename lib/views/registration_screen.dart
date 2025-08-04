import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import '../viewmodels/guard_viewmodel.dart';
import '../services/face_detection_service.dart';
import '../widgets/face_detection_overlay.dart';
import '../widgets/face_detection_status.dart';
import '../widgets/mock_face_detection_overlay.dart';

class RegistrationScreen extends StatefulWidget {
  @override
  _RegistrationScreenState createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _guardIdController = TextEditingController();
  final _nameController = TextEditingController();

  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isProcessing = false;
  bool _isDetecting = false;
  List<Face> _detectedFaces = [];
  Size _imageSize = Size.zero;
  bool _useMockDetection = false;
  int _detectionErrors = 0;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    _cameras = await availableCameras();
    if (_cameras!.isNotEmpty) {
      _controller = CameraController(
        _cameras!.first,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _controller!.initialize();

      // _startFaceDetection();

      setState(() {
        _imageSize = Size(
          _controller!.value.previewSize!.height,
          _controller!.value.previewSize!.width,
        );
      });
    }
  }

  // void _startFaceDetection() {
  //   try {
  //     _controller!.startImageStream(_processCameraImage);
  //   } catch (e) {
  //     print('Failed to start image stream: $e');
  //     _enableMockDetection();
  //   }
  // }

  // void _processCameraImage(CameraImage cameraImage) async {
  //   if (_isDetecting || _useMockDetection) return;

  //   _isDetecting = true;

  //   try {
  //     final faces = await FaceDetectionService.detectFacesRealTime(cameraImage);

  //     if (mounted) {
  //       setState(() {
  //         _detectedFaces = faces;
  //         _detectionErrors = 0;
  //       });
  //     }
  //   } catch (e) {
  //     _detectionErrors++;

  //     if (_detectionErrors > 10) {
  //       print('Too many detection errors, switching to mock mode');
  //       _enableMockDetection();
  //     }
  //   } finally {
  //     _isDetecting = false;
  //   }
  // }

  void _enableMockDetection() {
    setState(() {
      _useMockDetection = true;
      _detectedFaces = [];
    });

    try {
      _controller?.stopImageStream();
    } catch (e) {
      print('Error stopping image stream: $e');
    }

    Future.delayed(Duration(seconds: 1), () {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Face detection running in demo mode'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    try {
      _controller?.stopImageStream();
    } catch (e) {
      print('Error stopping image stream on dispose: $e');
    }
    _controller?.dispose();
    _guardIdController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Register New Guard'),
        backgroundColor: Colors.green[600],
        foregroundColor: Colors.white,
        actions: [
          if (_useMockDetection)
            IconButton(
              icon: Icon(Icons.refresh),
              onPressed: _retryRealDetection,
              tooltip: 'Retry Real Detection',
            ),
          IconButton(
            icon: Icon(Icons.flip_camera_ios),
            onPressed: _switchCamera,
            tooltip: 'Switch Camera',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Guard Information',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _guardIdController,
                decoration: InputDecoration(
                  labelText: 'Guard ID',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter Guard ID';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter full name';
                  }
                  return null;
                },
              ),
              SizedBox(height: 24),
              Text(
                'Face Registration',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              Container(
                height: 400,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: _controller == null || !_controller!.value.isInitialized
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text('Initializing camera...'),
                          ],
                        ),
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Stack(
                          children: [
                            // Camera Preview
                            CameraPreview(_controller!),

                            // Face Detection Overlay (Real or Mock)
                            if (_imageSize != Size.zero)
                              Positioned.fill(
                                child: _useMockDetection
                                    ? MockFaceDetectionOverlay(
                                        screenSize: Size(
                                          MediaQuery.of(context).size.width -
                                              32,
                                          400,
                                        ),
                                        showMockFace: true,
                                      )
                                    : FaceDetectionOverlay(
                                        faces: _detectedFaces,
                                        imageSize: _imageSize,
                                        screenSize: Size(
                                          MediaQuery.of(context).size.width -
                                              32,
                                          400,
                                        ),
                                        cameraLensDirection: _controller!
                                            .description.lensDirection,
                                        showConfidence: true,
                                        showLandmarks: false,
                                      ),
                              ),

                            // Face Detection Status
                            Positioned(
                              top: 8,
                              left: 8,
                              right: 8,
                              child: _useMockDetection
                                  ? _buildMockStatus()
                                  : FaceDetectionStatus(
                                      faces: _detectedFaces,
                                      isProcessing: _isProcessing,
                                    ),
                            ),
                          ],
                        ),
                      ),
              ),
              SizedBox(height: 16),

              // Face quality feedback
              if (_detectedFaces.isNotEmpty || _useMockDetection)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12),
                  margin: EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color:
                        _canRegister() ? Colors.green[50] : Colors.orange[50],
                    border: Border.all(
                      color: _canRegister()
                          ? Colors.green[300]!
                          : Colors.orange[300]!,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _canRegister() ? Icons.check_circle : Icons.warning,
                        color: _canRegister()
                            ? Colors.green[700]
                            : Colors.orange[700],
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _canRegister()
                              ? (_useMockDetection
                                  ? 'Demo mode - Ready for registration'
                                  : 'Good face quality! Ready for registration')
                              : 'Please improve face positioning for better quality',
                          style: TextStyle(
                            color: _canRegister()
                                ? Colors.green[800]
                                : Colors.orange[800],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              Consumer<GuardViewModel>(
                builder: (context, viewModel, child) {
                  if (viewModel.error != null) {
                    return Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(12),
                      margin: EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.red[50],
                        border: Border.all(color: Colors.red[300]!),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        viewModel.error!,
                        style: TextStyle(color: Colors.red[800]),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  return SizedBox.shrink();
                },
              ),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: (_isProcessing || !_canRegister())
                      ? null
                      : _registerGuard,
                  icon: _isProcessing
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Icon(Icons.camera_alt),
                  label:
                      Text(_isProcessing ? 'Registering...' : 'Register Guard'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        _canRegister() ? Colors.green : Colors.grey,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMockStatus() {
    return Container(
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'Demo Mode - Face Detected',
        style: TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  bool _canRegister() {
    if (_useMockDetection) return true;
    return _detectedFaces.isNotEmpty &&
        _detectedFaces.length == 1 &&
        _isGoodFaceQuality();
  }

  bool _isGoodFaceQuality() {
    if (_detectedFaces.isEmpty) return false;

    final Face face = _detectedFaces.first;
    final double faceArea = face.boundingBox.width * face.boundingBox.height;

    // Check face size
    final bool goodSize = faceArea > 10000;

    // Check liveness
    final double? leftEye = face.leftEyeOpenProbability;
    final double? rightEye = face.rightEyeOpenProbability;
    final bool isLive = (leftEye != null && rightEye != null)
        ? (leftEye > 0.5 && rightEye > 0.5)
        : true;

    return goodSize && isLive;
  }

  Future<void> _retryRealDetection() async {
    setState(() {
      _useMockDetection = false;
      _detectionErrors = 0;
    });

    try {
      // _startFaceDetection();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Retrying real face detection...'),
          backgroundColor: Colors.blue,
        ),
      );
    } catch (e) {
      print('Failed to retry real detection: $e');
      _enableMockDetection();
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras == null || _cameras!.length < 2) return;

    try {
      if (!_useMockDetection) {
        await _controller?.stopImageStream();
      }
    } catch (e) {
      print('Error stopping image stream during camera switch: $e');
    }

    await _controller?.dispose();

    final currentCamera = _controller!.description;
    final newCamera = _cameras!.firstWhere(
      (camera) => camera.lensDirection != currentCamera.lensDirection,
      orElse: () => _cameras!.first,
    );

    _controller = CameraController(
      newCamera,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    await _controller!.initialize();

    if (!_useMockDetection) {
      // _startFaceDetection();
    }

    setState(() {
      _imageSize = Size(
        _controller!.value.previewSize!.height,
        _controller!.value.previewSize!.width,
      );
    });
  }

  Future<void> _registerGuard() async {
    if (!_formKey.currentState!.validate()) return;
    if (_controller == null || !_controller!.value.isInitialized) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      // Stop image stream temporarily if not in mock mode
      if (!_useMockDetection) {
        try {
          await _controller!.stopImageStream();
        } catch (e) {
          print('Error stopping image stream: $e');
        }
      }

      final image = await _controller!.takePicture();
      print('📷 Registration image captured for ${_nameController.text}');

      // Convert XFile to ui.Image (simplified - you'd need proper conversion)
      // final uiImage = await _convertToUiImage(image);

      // For now, we'll simulate the process
      await Future.delayed(Duration(seconds: 3));

      // final success = await context.read<GuardViewModel>().registerGuard(
      //   guardId: _guardIdController.text,
      //   name: _nameController.text,
      //   faceImage: uiImage,
      // );

      // Simulate success for demo
      final success = true;

      if (success) {
        _showSuccessDialog();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Registration failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isProcessing = false;
      });

      // Restart image stream if not in mock mode
      if (!_useMockDetection &&
          _controller != null &&
          _controller!.value.isInitialized) {
        try {
          // _controller!.startImageStream(_processCameraImage);
        } catch (e) {
          print('Error restarting image stream: $e');
          _enableMockDetection();
        }
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text('Registration Successful'),
          ],
        ),
        content: Text(
          'Guard "${_nameController.text}" has been successfully registered!\n\n'
          'Face quality: ${_useMockDetection ? "Demo Mode" : (_isGoodFaceQuality() ? "Excellent" : "Good")}\n'
          'Detection: ${_useMockDetection ? "Demo Mode" : "Real Detection"}\n'
          'Faces detected: ${_useMockDetection ? 1 : _detectedFaces.length}\n\n'
          'They can now use this device for check-in/out.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: Text('OK'),
          ),
        ],
      ),
    );
  }
}
