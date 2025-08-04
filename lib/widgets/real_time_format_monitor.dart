import 'package:flutter/material.dart';
import 'dart:async';
import '../services/camera_format_monitor.dart';

class RealTimeFormatMonitor extends StatefulWidget {
  final bool isVisible;
  final VoidCallback? onToggleVisibility;

  const RealTimeFormatMonitor({
    Key? key,
    this.isVisible = true,
    this.onToggleVisibility,
  }) : super(key: key);

  @override
  _RealTimeFormatMonitorState createState() => _RealTimeFormatMonitorState();
}

class _RealTimeFormatMonitorState extends State<RealTimeFormatMonitor> {
  StreamSubscription<Map<String, dynamic>>? _formatSubscription;
  Map<String, dynamic> _currentStatus = {};

  @override
  void initState() {
    super.initState();
    _startListening();
  }

  void _startListening() {
    _formatSubscription =
        CameraFormatMonitor.instance.formatStream.listen((status) {
      if (mounted) {
        setState(() {
          _currentStatus = status;
        });
      }
    });
  }

  @override
  void dispose() {
    _formatSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isVisible) {
      return Positioned(
        top: 16,
        right: 16,
        child: FloatingActionButton.small(
          onPressed: widget.onToggleVisibility,
          backgroundColor: Colors.black54,
          child: Icon(Icons.monitor, color: Colors.white, size: 16),
        ),
      );
    }

    return Positioned(
      top: 16,
      left: 16,
      right: 16,
      child: Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.8),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with toggle button
            Row(
              children: [
                Icon(Icons.monitor, color: Colors.white, size: 16),
                SizedBox(width: 8),
                Text(
                  'Format Monitor',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Spacer(),
                IconButton(
                  onPressed: widget.onToggleVisibility,
                  icon: Icon(Icons.close, color: Colors.white, size: 16),
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(minWidth: 24, minHeight: 24),
                ),
              ],
            ),

            SizedBox(height: 8),

            // Current format info
            _buildCurrentFormatInfo(),

            SizedBox(height: 8),

            // Performance metrics
            _buildPerformanceMetrics(),

            SizedBox(height: 8),

            // Format analysis
            _buildFormatAnalysis(),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentFormatInfo() {
    final currentFormat =
        _currentStatus['current_format'] as Map<String, dynamic>? ?? {};

    if (currentFormat.isEmpty) {
      return Container(
        padding: EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.3),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          'No camera data available',
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
      );
    }

    final formatGroup = currentFormat['format_group'] as String? ?? 'Unknown';
    final width = currentFormat['width'] as int? ?? 0;
    final height = currentFormat['height'] as int? ?? 0;
    final planesCount = currentFormat['planes_count'] as int? ?? 0;
    final conversionSuccess =
        currentFormat['conversion_success'] as bool? ?? false;

    return Container(
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: conversionSuccess
            ? Colors.green.withOpacity(0.3)
            : Colors.red.withOpacity(0.3),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                conversionSuccess ? Icons.check_circle : Icons.error,
                color: conversionSuccess ? Colors.green : Colors.red,
                size: 14,
              ),
              SizedBox(width: 4),
              Text(
                'Format: ${_formatDisplayName(formatGroup)}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 2),
          Text(
            'Resolution: ${width}x${height} • Planes: $planesCount',
            style: TextStyle(color: Colors.white70, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceMetrics() {
    final performance =
        _currentStatus['performance'] as Map<String, dynamic>? ?? {};

    final fps = performance['fps'] as String? ?? '0.0';
    final totalFrames = performance['total_frames'] as int? ?? 0;
    final successRate = performance['success_rate'] as String? ?? '0.0';

    return Row(
      children: [
        Expanded(
          child: _buildMetricCard('FPS', fps, Colors.blue),
        ),
        SizedBox(width: 8),
        Expanded(
          child:
              _buildMetricCard('Frames', totalFrames.toString(), Colors.purple),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _buildMetricCard('Success', '${successRate}%', Colors.green),
        ),
      ],
    );
  }

  Widget _buildMetricCard(String label, String value, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.3),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormatAnalysis() {
    final analysis =
        _currentStatus['format_analysis'] as Map<String, dynamic>? ?? {};

    if (analysis.isEmpty) return SizedBox.shrink();

    final status = analysis['status'] as String? ?? 'Unknown';
    final compatibility = analysis['compatibility'] as String? ?? 'unknown';
    final planesAnalysis =
        analysis['planes_analysis'] as Map<String, dynamic>? ?? {};

    final memoryUsage = planesAnalysis['memory_usage_mb'] as double? ?? 0.0;

    return Container(
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _getCompatibilityColor(compatibility).withOpacity(0.3),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getCompatibilityIcon(compatibility),
                color: _getCompatibilityColor(compatibility),
                size: 12,
              ),
              SizedBox(width: 4),
              Expanded(
                child: Text(
                  status,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          if (memoryUsage > 0) ...[
            SizedBox(height: 2),
            Text(
              'Memory: ${memoryUsage.toStringAsFixed(2)} MB',
              style: TextStyle(color: Colors.white70, fontSize: 9),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDisplayName(String formatGroup) {
    if (formatGroup.contains('yuv420')) return 'YUV420';
    if (formatGroup.contains('nv21')) return 'NV21';
    if (formatGroup.contains('bgra8888')) return 'BGRA8888';
    return formatGroup.split('.').last.toUpperCase();
  }

  Color _getCompatibilityColor(String compatibility) {
    switch (compatibility) {
      case 'native_support':
        return Colors.green;
      case 'needs_conversion':
        return Colors.orange;
      case 'unknown':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getCompatibilityIcon(String compatibility) {
    switch (compatibility) {
      case 'native_support':
        return Icons.check_circle;
      case 'needs_conversion':
        return Icons.transform;
      case 'unknown':
        return Icons.warning;
      default:
        return Icons.help;
    }
  }
}
