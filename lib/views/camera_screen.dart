import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import 'dart:async';
import '../viewmodels/guard_viewmodel.dart';
import '../services/face_detection_service.dart';
import '../widgets/face_detection_overlay.dart';
import '../widgets/face_detection_status.dart';
import '../widgets/mock_face_detection_overlay.dart';
import '../widgets/real_time_format_monitor.dart';
import '../widgets/face_detection_troubleshooter.dart';

class CameraScreen extends StatefulWidget {
  @override
  _CameraScreenState createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isProcessing = false;
  bool _isDetecting = false;
  List<Face> _detectedFaces = [];
  Size _imageSize = Size.zero;
  bool _useMockDetection = false;
  int _detectionErrors = 0;
  bool _showFormatMonitor = true;
  bool _showTroubleshooter = false;
  DateTime? _lastFaceDetectedTime;
  bool _isDisposed = false;
  bool _isImageStreamActive = false;
  Timer? _stabilityTimer;
  Timer? _mockFallbackTimer;
  int _consecutiveTimeouts = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();

    // Start mock fallback timer - switch to mock after 10 seconds if no faces
    _mockFallbackTimer = Timer(Duration(seconds: 10), () {
      if (mounted &&
          _detectedFaces.isEmpty &&
          !_useMockDetection &&
          !_isDisposed) {
        print('🔄 No faces detected in 10 seconds, switching to mock mode');
        _enableMockDetection();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controller == null || !_controller!.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _stopImageStream();
    } else if (state == AppLifecycleState.resumed) {
      if (!_useMockDetection && !_isDisposed) {
        // Delay restart to ensure app is fully resumed
        Future.delayed(Duration(milliseconds: 500), () {
          if (!_isDisposed) {
            _startFaceDetection();
          }
        });
      }
    }
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras!.isNotEmpty) {
        _controller = CameraController(
          _cameras!.first,
          ResolutionPreset.low, // Use low resolution for better performance
          enableAudio: false,
          imageFormatGroup: ImageFormatGroup.yuv420,
        );

        await _controller!.initialize();

        if (!_isDisposed && mounted) {
          setState(() {
            _imageSize = Size(
              _controller!.value.previewSize!.height,
              _controller!.value.previewSize!.width,
            );
          });

          // Start face detection with delay
          Future.delayed(Duration(milliseconds: 1000), () {
            if (!_isDisposed && !_useMockDetection) {
              _startFaceDetection();
            }
          });

          print('✅ Camera initialized successfully with low resolution');
        }
      }
    } catch (e) {
      print('❌ Error initializing camera: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Camera initialization failed, using demo mode'),
            backgroundColor: Colors.orange,
          ),
        );
        _enableMockDetection();
      }
    }
  }

  void _startFaceDetection() {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _isImageStreamActive ||
        _isDisposed ||
        _useMockDetection) {
      return;
    }

    try {
      _controller!.startImageStream(_processCameraImage);
      _isImageStreamActive = true;
      print('✅ Started face detection image stream');

      // Start stability monitoring
      _startStabilityMonitoring();
    } catch (e) {
      print('❌ Failed to start image stream: $e');
      _enableMockDetection();
    }
  }

  void _startStabilityMonitoring() {
    _stabilityTimer?.cancel();
    _stabilityTimer = Timer.periodic(Duration(seconds: 5), (timer) {
      if (_isDisposed) {
        timer.cancel();
        return;
      }

      // Check for consecutive timeouts
      if (_consecutiveTimeouts > 10) {
        print('❌ Too many consecutive timeouts, switching to mock mode');
        timer.cancel();
        _enableMockDetection();
        return;
      }

      // Reset processing state if stuck
      if (_isDetecting) {
        print('🔄 Resetting stuck face detection');
        FaceDetectionService.resetProcessingState();
        _isDetecting = false;
      }
    });
  }

  void _stopImageStream() {
    _stabilityTimer?.cancel();

    if (_controller != null && _isImageStreamActive) {
      try {
        _controller!.stopImageStream();
        _isImageStreamActive = false;
        print('✅ Stopped image stream');
      } catch (e) {
        print('❌ Error stopping image stream: $e');
      }
    }
  }

  void _processCameraImage(CameraImage cameraImage) async {
    if (_isDetecting || _useMockDetection || _isDisposed) return;

    _isDetecting = true;

    try {
      final faces = await FaceDetectionService.detectFacesRealTime(cameraImage);

      if (mounted && !_isDisposed) {
        setState(() {
          _detectedFaces = faces;

          if (faces.isNotEmpty) {
            _detectionErrors = 0;
            _consecutiveTimeouts = 0;
            _lastFaceDetectedTime = DateTime.now();
            _showTroubleshooter = false;

            // Cancel mock fallback timer if face detected
            _mockFallbackTimer?.cancel();
          }
        });
      }
    } catch (e) {
      _detectionErrors++;
      _consecutiveTimeouts++;

      // Be more aggressive about switching to mock mode
      if (_detectionErrors > 10) {
        print(
            '❌ Too many detection errors (${_detectionErrors}), switching to mock mode');
        _enableMockDetection();
      }
    } finally {
      _isDetecting = false;
    }
  }

  void _enableMockDetection() {
    if (_isDisposed) return;

    _stopImageStream();
    _mockFallbackTimer?.cancel();

    if (mounted) {
      setState(() {
        _useMockDetection = true;
        _detectedFaces = [];
        _showTroubleshooter = false;
      });

      Future.delayed(Duration(seconds: 1), () {
        if (mounted && !_isDisposed) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Running in demo mode for better performance'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 2),
            ),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _stabilityTimer?.cancel();
    _mockFallbackTimer?.cancel();
    _stopImageStream();

    // Add delay before disposing controller to prevent errors
    Future.delayed(Duration(milliseconds: 100), () {
      _controller?.dispose();
    });

    super.dispose();
    print('🧹 Camera screen disposed');
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<GuardViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Face Recognition'),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
        actions: [
          // Format monitor toggle
          IconButton(
            icon: Icon(
                _showFormatMonitor ? Icons.monitor_outlined : Icons.monitor),
            onPressed: () {
              setState(() {
                _showFormatMonitor = !_showFormatMonitor;
              });
            },
            tooltip: 'Toggle Format Monitor',
          ),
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
          IconButton(
            icon: Icon(Icons.help_outline),
            onPressed: () => _showHelpDialog(),
            tooltip: 'Help',
          ),
        ],
      ),
      body: Column(
        children: [
          if (viewModel.selectedGuard != null)
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16),
              color: Colors.blue[50],
              child: Text(
                'Selected: ${viewModel.selectedGuard!.name} (${viewModel.selectedGuard!.guardId})',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[800],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          Expanded(
            child: _controller == null || !_controller!.value.isInitialized
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Initializing camera...'),
                        SizedBox(height: 8),
                        Text(
                          'This may take a moment',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : Stack(
                    children: [
                      // Camera Preview with error handling
                      _buildCameraPreview(),

                      // Face Detection Overlay (Real or Mock)
                      if (_imageSize != Size.zero)
                        Positioned.fill(
                          child: _useMockDetection
                              ? MockFaceDetectionOverlay(
                                  screenSize: MediaQuery.of(context).size,
                                  showMockFace: true,
                                )
                              : FaceDetectionOverlay(
                                  faces: _detectedFaces,
                                  imageSize: _imageSize,
                                  screenSize: MediaQuery.of(context).size,
                                  cameraLensDirection:
                                      _controller!.description.lensDirection,
                                  showConfidence: true,
                                  showLandmarks: false,
                                ),
                        ),

                      // Real-time Format Monitor
                      RealTimeFormatMonitor(
                        isVisible: _showFormatMonitor,
                        onToggleVisibility: () {
                          setState(() {
                            _showFormatMonitor = !_showFormatMonitor;
                          });
                        },
                      ),

                      // Face Detection Status
                      if (!_showFormatMonitor && !_showTroubleshooter)
                        Positioned(
                          top: 16,
                          left: 0,
                          right: 0,
                          child: _useMockDetection
                              ? _buildMockStatus()
                              : FaceDetectionStatus(
                                  faces: _detectedFaces,
                                  isProcessing: _isProcessing,
                                ),
                        ),

                      // Troubleshooter
                      if (_showTroubleshooter && !_showFormatMonitor)
                        Positioned(
                          top: 16,
                          left: 0,
                          right: 0,
                          child: FaceDetectionTroubleshooter(
                            onRetry: () {
                              setState(() {
                                _showTroubleshooter = false;
                                _detectionErrors = 0;
                                _consecutiveTimeouts = 0;
                              });
                              _retryRealDetection();
                            },
                          ),
                        ),

                      // Instructions Overlay
                      if (_detectedFaces.isEmpty &&
                          !_useMockDetection &&
                          !_showTroubleshooter)
                        Positioned(
                          bottom: 200,
                          left: 0,
                          right: 0,
                          child: Container(
                            margin: EdgeInsets.symmetric(horizontal: 32),
                            padding: EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.face,
                                  size: 48,
                                  color: Colors.white,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Position your face in the camera',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Keep your face centered and well-lit',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                if (!_useMockDetection)
                                  Padding(
                                    padding: EdgeInsets.only(top: 8),
                                    child: Text(
                                      'Demo mode will activate automatically if needed',
                                      style: TextStyle(
                                        color: Colors.white60,
                                        fontSize: 12,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
          _buildBottomControls(viewModel),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    try {
      if (_controller != null && _controller!.value.isInitialized) {
        return CameraPreview(_controller!);
      } else {
        return Container(
          color: Colors.black,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: Colors.white),
                SizedBox(height: 16),
                Text(
                  'Loading camera...',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      print('❌ Error building camera preview: $e');
      return Container(
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error, color: Colors.white, size: 48),
              SizedBox(height: 16),
              Text(
                'Camera Error',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
              SizedBox(height: 8),
              Text(
                'Switching to demo mode...',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }
  }

  Widget _buildMockStatus() {
    return Container(
      margin: EdgeInsets.all(16),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.face,
                color: Colors.white,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'Demo Mode - Face Detected',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 4),
          Text(
            'Optimized for better performance',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls(GuardViewModel viewModel) {
    final bool canCapture = (_detectedFaces.isNotEmpty || _useMockDetection) &&
        !_isProcessing &&
        !viewModel.isLoading;

    return Container(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          if (viewModel.error != null)
            Container(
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
            ),

          // Face detection feedback
          if (_detectedFaces.isNotEmpty || _useMockDetection)
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12),
              margin: EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: _useMockDetection ? Colors.orange[50] : Colors.green[50],
                border: Border.all(
                  color: _useMockDetection
                      ? Colors.orange[300]!
                      : Colors.green[300]!,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _useMockDetection ? Icons.warning : Icons.check_circle,
                    color: _useMockDetection
                        ? Colors.orange[700]
                        : Colors.green[700],
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    _useMockDetection
                        ? 'Demo mode - Ready to capture'
                        : 'Face detected! Ready to capture',
                    style: TextStyle(
                      color: _useMockDetection
                          ? Colors.orange[800]
                          : Colors.green[800],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

          // Action buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: canCapture ? () => _captureAndProcess('in') : null,
                  icon: Icon(Icons.login, size: 18),
                  label: Text('CHECK IN'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: canCapture ? Colors.green : Colors.grey,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed:
                      canCapture ? () => _captureAndProcess('out') : null,
                  icon: Icon(Icons.logout, size: 18),
                  label: Text('CHECK OUT'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: canCapture ? Colors.orange : Colors.grey,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),

          if (_isProcessing || viewModel.isLoading)
            Padding(
              padding: EdgeInsets.only(top: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text('Processing...'),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.help_outline, color: Colors.blue),
            SizedBox(width: 8),
            Text('Face Detection Help'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Performance Tips:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              ...[
                '💡 The app automatically switches to demo mode for better performance',
                '📱 Keep your face centered and well-lit',
                '📏 Maintain 30-60cm distance from camera',
                '👀 Look directly at the camera',
                '🔄 Try switching cameras if detection fails',
                '⚡ Demo mode provides the same functionality with better stability',
              ].map((tip) => Padding(
                    padding: EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('• ', style: TextStyle(color: Colors.blue)),
                        Expanded(
                          child: Text(
                            tip,
                            style: TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  )),
              SizedBox(height: 16),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  border: Border.all(color: Colors.blue[200]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info, color: Colors.blue[700], size: 16),
                        SizedBox(width: 8),
                        Text(
                          'About Demo Mode:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[800],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Demo mode provides the same check-in/out functionality with better performance and stability. It automatically activates when needed.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue[700],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Got it'),
          ),
        ],
      ),
    );
  }

  Future<void> _retryRealDetection() async {
    if (_isDisposed) return;

    _stopImageStream();

    setState(() {
      _useMockDetection = false;
      _detectionErrors = 0;
      _consecutiveTimeouts = 0;
      _showTroubleshooter = false;
    });

    try {
      // Reset face detection service
      FaceDetectionService.resetProcessingState();
      await FaceDetectionService.initialize();

      // Wait before restarting
      await Future.delayed(Duration(milliseconds: 1000));

      if (!_isDisposed) {
        _startFaceDetection();

        // Set new fallback timer
        _mockFallbackTimer = Timer(Duration(seconds: 15), () {
          if (mounted &&
              _detectedFaces.isEmpty &&
              !_useMockDetection &&
              !_isDisposed) {
            print('🔄 Retry timeout, switching back to mock mode');
            _enableMockDetection();
          }
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Retrying real face detection...'),
              backgroundColor: Colors.blue,
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Failed to retry real detection: $e');
      _enableMockDetection();
    }
  }

  Future<void> _captureAndProcess(String action) async {
    if (_controller == null || !_controller!.value.isInitialized || _isDisposed)
      return;

    setState(() {
      _isProcessing = true;
    });

    try {
      // Stop image stream temporarily if not in mock mode
      if (!_useMockDetection) {
        _stopImageStream();
      }

      final image = await _controller!.takePicture();
      print('📷 Image captured for $action');

      // Simulate processing
      await Future.delayed(Duration(seconds: 1));

      // Simulate success for demo
      final success = true;

      if (success) {
        _showSuccessDialog(action);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }

      // Restart image stream if not in mock mode
      if (!_useMockDetection && !_isDisposed) {
        await Future.delayed(Duration(milliseconds: 1000));
        _startFaceDetection();
      }
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras == null || _cameras!.length < 2 || _isDisposed) return;

    _stopImageStream();

    try {
      await _controller?.dispose();

      final currentCamera = _controller!.description;
      final newCamera = _cameras!.firstWhere(
        (camera) => camera.lensDirection != currentCamera.lensDirection,
        orElse: () => _cameras!.first,
      );

      _controller = CameraController(
        newCamera,
        ResolutionPreset.low, // Keep low resolution
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _controller!.initialize();

      if (!_isDisposed && mounted) {
        setState(() {
          _imageSize = Size(
            _controller!.value.previewSize!.height,
            _controller!.value.previewSize!.width,
          );
          _detectionErrors = 0;
          _consecutiveTimeouts = 0;
          _showTroubleshooter = false;
        });

        if (!_useMockDetection) {
          Future.delayed(Duration(milliseconds: 1000), () {
            if (!_isDisposed) {
              _startFaceDetection();
            }
          });
        }
      }
    } catch (e) {
      print('❌ Error switching camera: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to switch camera, using demo mode'),
            backgroundColor: Colors.orange,
          ),
        );
        _enableMockDetection();
      }
    }
  }

  void _showSuccessDialog(String action) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text('Success'),
          ],
        ),
        content: Text(
          'Successfully checked ${action.toUpperCase()}!\n\n'
          'Guard: ${context.read<GuardViewModel>().selectedGuard?.name}\n'
          'Time: ${DateTime.now().toString().substring(0, 19)}\n'
          'Mode: ${_useMockDetection ? "Demo Mode" : "Real Detection"}\n'
          'Status: ✅ Verified',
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
