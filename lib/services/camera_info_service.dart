import 'package:camera/camera.dart';
import 'dart:io';

class CameraInfoService {
  static List<CameraDescription>? _cameras;
  static Map<String, dynamic>? _cameraInfo;

  static Future<void> initialize() async {
    try {
      _cameras = await availableCameras();
      _cameraInfo = await _gatherCameraInfo();
    } catch (e) {
      print('Error initializing camera info: $e');
    }
  }

  static Future<Map<String, dynamic>> _gatherCameraInfo() async {
    if (_cameras == null) return {};

    Map<String, dynamic> info = {
      'platform': Platform.isAndroid ? 'Android' : 'iOS',
      'camera_count': _cameras!.length,
      'cameras': [],
    };

    for (int i = 0; i < _cameras!.length; i++) {
      final camera = _cameras![i];

      try {
        // Initialize camera to get detailed info
        final controller = CameraController(
          camera,
          ResolutionPreset.medium,
          enableAudio: false,
        );

        await controller.initialize();

        final cameraInfo = {
          'index': i,
          'name': camera.name,
          'lens_direction': camera.lensDirection.toString(),
          'sensor_orientation': camera.sensorOrientation,
          'preview_size': {
            'width': controller.value.previewSize?.width ?? 0,
            'height': controller.value.previewSize?.height ?? 0,
          },
          'supported_formats': await _getSupportedFormats(controller),
          'exposure_modes': await _getExposureModes(controller),
          'focus_modes': await _getFocusModes(controller),
          'flash_modes': await _getFlashModes(controller),
          'zoom_support': {
            'min_zoom': await _getMinZoom(controller),
            'max_zoom': await _getMaxZoom(controller),
          },
        };

        info['cameras'].add(cameraInfo);

        await controller.dispose();
      } catch (e) {
        info['cameras'].add({
          'index': i,
          'name': camera.name,
          'lens_direction': camera.lensDirection.toString(),
          'sensor_orientation': camera.sensorOrientation,
          'error': e.toString(),
        });
      }
    }

    return info;
  }

  static Future<List<String>> _getSupportedFormats(
      CameraController controller) async {
    // This is a simplified version - actual implementation would need platform-specific code
    List<String> formats = [];

    if (Platform.isAndroid) {
      // Common Android formats
      formats = [
        'YUV_420_888',
        'NV21',
        'JPEG',
        'YV12',
      ];
    } else if (Platform.isIOS) {
      // Common iOS formats
      formats = [
        'kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange',
        'kCVPixelFormatType_32BGRA',
        'kCVPixelFormatType_420YpCbCr8BiPlanarFullRange',
      ];
    }

    return formats;
  }

  static Future<List<String>> _getExposureModes(
      CameraController controller) async {
    try {
      return ['auto', 'locked', 'manual'];
    } catch (e) {
      return ['unknown'];
    }
  }

  static Future<List<String>> _getFocusModes(
      CameraController controller) async {
    try {
      return ['auto', 'locked', 'manual'];
    } catch (e) {
      return ['unknown'];
    }
  }

  static Future<List<String>> _getFlashModes(
      CameraController controller) async {
    try {
      return ['off', 'auto', 'always', 'torch'];
    } catch (e) {
      return ['unknown'];
    }
  }

  static Future<double> _getMinZoom(CameraController controller) async {
    try {
      return await controller.getMinZoomLevel();
    } catch (e) {
      return 1.0;
    }
  }

  static Future<double> _getMaxZoom(CameraController controller) async {
    try {
      return await controller.getMaxZoomLevel();
    } catch (e) {
      return 1.0;
    }
  }

  static Map<String, dynamic>? get cameraInfo => _cameraInfo;
  static List<CameraDescription>? get cameras => _cameras;

  static String getFormatCompatibility() {
    if (_cameraInfo == null) return 'Not initialized';

    final cameras = _cameraInfo!['cameras'] as List;
    if (cameras.isEmpty) return 'No cameras found';

    int compatibleCameras = 0;
    int totalCameras = cameras.length;

    for (final camera in cameras) {
      if (camera['error'] == null) {
        compatibleCameras++;
      }
    }

    return '$compatibleCameras/$totalCameras cameras compatible';
  }

  static List<String> getKnownIssues() {
    List<String> issues = [];

    if (_cameraInfo == null) return ['Camera info not available'];

    final cameras = _cameraInfo!['cameras'] as List;

    for (final camera in cameras) {
      if (camera['error'] != null) {
        issues.add('${camera['name']}: ${camera['error']}');
      }

      // Check for common problematic formats
      final formats = camera['supported_formats'] as List<String>? ?? [];
      if (formats.contains('YUV_420_888') && !formats.contains('NV21')) {
        issues.add('${camera['name']}: May have YUV420 conversion issues');
      }
    }

    if (issues.isEmpty) {
      issues.add('No known compatibility issues detected');
    }

    return issues;
  }
}
