import 'package:flutter/material.dart';
import '../services/camera_format_monitor.dart';

class FormatHistoryViewer extends StatefulWidget {
  @override
  _FormatHistoryViewerState createState() => _FormatHistoryViewerState();
}

class _FormatHistoryViewerState extends State<FormatHistoryViewer> {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 300,
      child: StreamBuilder<Map<String, dynamic>>(
        stream: CameraFormatMonitor.instance.formatStream,
        builder: (context, snapshot) {
          final status = CameraFormatMonitor.instance.getCurrentStatus();
          final history =
              status['format_history'] as List<Map<String, dynamic>>? ?? [];
          final statistics = CameraFormatMonitor.instance.getFormatStatistics();
          final performance =
              status['performance'] as Map<String, dynamic>? ?? {};

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Performance Summary
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.analytics,
                            color: Colors.blue[700], size: 16),
                        SizedBox(width: 8),
                        Text(
                          'Real-time Performance',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[800],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _buildPerformanceMetric(
                            'FPS',
                            performance['fps']?.toString() ?? '0.0',
                            Colors.green,
                          ),
                        ),
                        Expanded(
                          child: _buildPerformanceMetric(
                            'Success Rate',
                            '${performance['success_rate'] ?? '0.0'}%',
                            _getSuccessRateColor(performance['success_rate']),
                          ),
                        ),
                        Expanded(
                          child: _buildPerformanceMetric(
                            'Total Frames',
                            performance['total_frames']?.toString() ?? '0',
                            Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(height: 16),

              // Format Statistics
              if (statistics.isNotEmpty) ...[
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.camera_alt,
                              color: Colors.grey[700], size: 16),
                          SizedBox(width: 8),
                          Text(
                            'Format Analysis',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                          'Most Common: ${_formatDisplayName(statistics['most_common_format'])}'),
                      Text(
                          'Average Resolution: ${statistics['average_resolution']}'),
                      SizedBox(height: 8),
                      _buildFormatDistribution(statistics['format_distribution']
                          as Map<String, int>),
                    ],
                  ),
                ),
                SizedBox(height: 16),
              ],

              // Recent History
              Text(
                'Recent Format History',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              SizedBox(height: 8),

              Expanded(
                child: history.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.info_outline,
                                color: Colors.grey[400], size: 32),
                            SizedBox(height: 8),
                            Text(
                              'No format history available',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                            Text(
                              'Start camera to see real-time data',
                              style: TextStyle(
                                  color: Colors.grey[500], fontSize: 12),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: history.length,
                        itemBuilder: (context, index) {
                          final record = history[
                              history.length - 1 - index]; // Reverse order
                          return _buildHistoryItem(record);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPerformanceMetric(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Color _getSuccessRateColor(dynamic successRate) {
    if (successRate == null) return Colors.grey;

    final rate = double.tryParse(successRate.toString()) ?? 0.0;
    if (rate >= 80) return Colors.green;
    if (rate >= 60) return Colors.orange;
    return Colors.red;
  }

  Widget _buildFormatDistribution(Map<String, int> distribution) {
    if (distribution.isEmpty) {
      return Text(
        'No format data available',
        style: TextStyle(color: Colors.grey[600], fontSize: 12),
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: distribution.entries.map((entry) {
        return Container(
          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: _getFormatColor(entry.key),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            '${_formatDisplayName(entry.key)}: ${entry.value}',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHistoryItem(Map<String, dynamic> record) {
    final timestamp = DateTime.parse(record['timestamp']);
    final formatGroup = record['format_group'] as String;
    final width = record['width'] as int;
    final height = record['height'] as int;
    final conversionSuccess = record['conversion_success'] as bool;
    final planesCount = record['planes_count'] as int;

    return Container(
      margin: EdgeInsets.only(bottom: 6),
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: conversionSuccess ? Colors.green[50] : Colors.red[50],
        border: Border.all(
          color: conversionSuccess ? Colors.green[200]! : Colors.red[200]!,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: conversionSuccess ? Colors.green : Colors.red,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _getFormatColor(formatGroup),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        _formatDisplayName(formatGroup),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(width: 8),
                    Text(
                      '${width}x${height}',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    Spacer(),
                    Text(
                      '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}:${timestamp.second.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      conversionSuccess ? Icons.check_circle : Icons.error,
                      size: 12,
                      color: conversionSuccess
                          ? Colors.green[700]
                          : Colors.red[700],
                    ),
                    SizedBox(width: 4),
                    Text(
                      conversionSuccess ? 'Conversion OK' : 'Conversion Failed',
                      style: TextStyle(
                        fontSize: 11,
                        color: conversionSuccess
                            ? Colors.green[700]
                            : Colors.red[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(width: 8),
                    Text(
                      '$planesCount planes',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDisplayName(String formatGroup) {
    if (formatGroup.contains('yuv420')) return 'YUV420';
    if (formatGroup.contains('nv21')) return 'NV21';
    if (formatGroup.contains('bgra8888')) return 'BGRA8888';
    if (formatGroup.contains('jpeg')) return 'JPEG';
    return formatGroup.split('.').last.toUpperCase();
  }

  Color _getFormatColor(String format) {
    if (format.contains('yuv420')) return Colors.orange;
    if (format.contains('nv21')) return Colors.green;
    if (format.contains('bgra8888')) return Colors.blue;
    if (format.contains('jpeg')) return Colors.purple;
    return Colors.grey;
  }
}
