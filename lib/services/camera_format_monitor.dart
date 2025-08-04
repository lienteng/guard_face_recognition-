import 'package:camera/camera.dart';
import 'dart:async';

class CameraFormatMonitor {
  static final CameraFormatMonitor _instance = CameraFormatMonitor._internal();
  factory CameraFormatMonitor() => _instance;
  static CameraFormatMonitor get instance => _instance;
  CameraFormatMonitor._internal();

  // Current monitoring data
  Map<String, dynamic> _currentFormat = {};
  final List<Map<String, dynamic>> _formatHistory = [];
  Timer? _performanceTimer;
  int _frameCount = 0;
  int _successfulConversions = 0;
  int _failedConversions = 0;
  DateTime? _lastFrameTime;
  double _currentFPS = 0.0;
  bool _isMonitoring = false;

  // Stream controller for real-time updates
  final StreamController<Map<String, dynamic>> _formatStreamController =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get formatStream =>
      _formatStreamController.stream;
  List<Map<String, dynamic>> get formatHistory =>
      List.unmodifiable(_formatHistory);

  void startMonitoring() {
    if (_isMonitoring) return;

    _isMonitoring = true;
    print('📊 Camera format monitoring started');

    _performanceTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      _calculateFPS();
      _broadcastUpdate();
    });
  }

  void stopMonitoring() {
    if (!_isMonitoring) return;

    _isMonitoring = false;
    _performanceTimer?.cancel();
    _performanceTimer = null;
    print('📊 Camera format monitoring stopped');
  }

  void recordCameraImage(CameraImage cameraImage,
      {bool conversionSuccess = true}) {
    if (!_isMonitoring) return;

    _frameCount++;
    _lastFrameTime = DateTime.now();

    if (conversionSuccess) {
      _successfulConversions++;
    } else {
      _failedConversions++;
    }

    final formatInfo = {
      'timestamp': DateTime.now().toIso8601String(),
      'format_group': cameraImage.format.group.toString(),
      'width': cameraImage.width,
      'height': cameraImage.height,
      'planes_count': cameraImage.planes.length,
      'conversion_success': conversionSuccess,
      'plane_details': cameraImage.planes
          .map((plane) => {
                'bytes_per_row': plane.bytesPerRow,
                'bytes_per_pixel': plane.bytesPerPixel,
                'height': plane.height,
                'width': plane.width,
                'bytes_length': plane.bytes.length,
              })
          .toList(),
    };

    _currentFormat = formatInfo;

    // Keep only last 50 format records
    _formatHistory.add(formatInfo);
    if (_formatHistory.length > 50) {
      _formatHistory.removeAt(0);
    }
  }

  void _calculateFPS() {
    if (_lastFrameTime != null) {
      final now = DateTime.now();
      final timeDiff = now.difference(_lastFrameTime!).inMilliseconds;
      if (timeDiff > 0) {
        _currentFPS = _frameCount / (timeDiff / 1000.0);
      }
    }

    // Reset frame count for next calculation
    _frameCount = 0;
  }

  void _broadcastUpdate() {
    final update = getCurrentStatus();
    _formatStreamController.add(update);
  }

  Map<String, dynamic> getCurrentStatus() {
    return {
      'current_format': _currentFormat,
      'format_history': _formatHistory,
      'performance': {
        'fps': _currentFPS.toStringAsFixed(1),
        'total_frames': _successfulConversions + _failedConversions,
        'successful_conversions': _successfulConversions,
        'failed_conversions': _failedConversions,
        'success_rate': _getTotalFrames() > 0
            ? ((_successfulConversions / _getTotalFrames()) * 100)
                .toStringAsFixed(1)
            : '0.0',
        'last_frame_time': _lastFrameTime?.toIso8601String(),
      },
      'format_analysis': _analyzeCurrentFormat(),
    };
  }

  int _getTotalFrames() {
    return _successfulConversions + _failedConversions;
  }

  Map<String, dynamic> _analyzeCurrentFormat() {
    if (_currentFormat.isEmpty) {
      return {
        'status': 'No data',
        'compatibility': 'unknown',
        'recommendations': [],
      };
    }

    final formatGroup = _currentFormat['format_group'] as String;
    final planesCount = _currentFormat['planes_count'] as int;

    String compatibility;
    List<String> recommendations = [];
    String status;

    if (formatGroup.contains('yuv420')) {
      compatibility = 'needs_conversion';
      status = 'YUV420 format detected - automatic conversion active';
      recommendations.add('Format requires YUV420 to NV21 conversion');
      recommendations.add('Performance may be slightly reduced');
    } else if (formatGroup.contains('nv21')) {
      compatibility = 'native_support';
      status = 'NV21 format - optimal compatibility';
      recommendations.add('Native ML Kit support - best performance');
    } else if (formatGroup.contains('bgra8888')) {
      compatibility = 'native_support';
      status = 'BGRA8888 format - good compatibility';
      recommendations.add('Native ML Kit support');
    } else {
      compatibility = 'unknown';
      status = 'Unknown format - using fallback conversion';
      recommendations.add('Format may require custom conversion');
      recommendations.add('Consider switching camera if available');
    }

    return {
      'status': status,
      'compatibility': compatibility,
      'recommendations': recommendations,
      'planes_analysis': _analyzePlanes(),
    };
  }

  Map<String, dynamic> _analyzePlanes() {
    if (_currentFormat.isEmpty) return {};

    final planes = _currentFormat['plane_details'] as List;

    return {
      'count': planes.length,
      'total_bytes': planes.fold<int>(
          0, (sum, plane) => sum + (plane['bytes_length'] as int)),
      'y_plane_size': planes.isNotEmpty ? planes[0]['bytes_length'] : 0,
      'uv_plane_sizes': planes.length > 1
          ? planes.skip(1).map((p) => p['bytes_length']).toList()
          : [],
      'memory_usage_mb': _calculateMemoryUsage(planes),
    };
  }

  double _calculateMemoryUsage(List planes) {
    final totalBytes = planes.fold<int>(
        0, (sum, plane) => sum + (plane['bytes_length'] as int));
    return totalBytes / (1024 * 1024); // Convert to MB
  }

  // Get format statistics
  Map<String, dynamic> getFormatStatistics() {
    if (_formatHistory.isEmpty) {
      return {
        'total_frames': 0,
        'success_rate': 0.0,
        'most_common_format': 'none',
        'average_resolution': '0x0',
        'format_distribution': <String, int>{},
      };
    }

    final formatCounts = <String, int>{};
    final conversionStats = <String, Map<String, int>>{};

    for (final record in _formatHistory) {
      final format = record['format_group'] as String;
      final success = record['conversion_success'] as bool;

      formatCounts[format] = (formatCounts[format] ?? 0) + 1;

      if (!conversionStats.containsKey(format)) {
        conversionStats[format] = {'success': 0, 'failed': 0};
      }

      if (success) {
        conversionStats[format]!['success'] =
            conversionStats[format]!['success']! + 1;
      } else {
        conversionStats[format]!['failed'] =
            conversionStats[format]!['failed']! + 1;
      }
    }

    final totalFrames = _formatHistory.length;
    final successfulFrames =
        _formatHistory.where((f) => f['conversion_success']).length;
    final successRate = (successfulFrames / totalFrames) * 100;

    // Calculate average resolution
    final avgWidth =
        _formatHistory.map((f) => f['width'] as int).reduce((a, b) => a + b) /
            totalFrames;
    final avgHeight =
        _formatHistory.map((f) => f['height'] as int).reduce((a, b) => a + b) /
            totalFrames;

    return {
      'total_frames': totalFrames,
      'success_rate': successRate,
      'most_common_format': formatCounts.entries.isNotEmpty
          ? formatCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key
          : 'none',
      'average_resolution': '${avgWidth.round()}x${avgHeight.round()}',
      'format_distribution': formatCounts,
      'conversion_stats': conversionStats,
    };
  }

  void reset() {
    _currentFormat.clear();
    _formatHistory.clear();
    _frameCount = 0;
    _successfulConversions = 0;
    _failedConversions = 0;
    _lastFrameTime = null;
    _currentFPS = 0.0;
  }

  void dispose() {
    stopMonitoring();
    _formatStreamController.close();
    _formatHistory.clear();
  }
}
