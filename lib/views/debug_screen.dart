import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import '../viewmodels/guard_viewmodel.dart';
import '../services/camera_info_service.dart';
import '../services/face_detection_service.dart';
import '../widgets/format_history_viewer.dart';

class DebugScreen extends StatefulWidget {
  @override
  _DebugScreenState createState() => _DebugScreenState();
}

class _DebugScreenState extends State<DebugScreen> {
  Map<String, dynamic> _statistics = {};
  List<Map<String, dynamic>> _attendanceWithNames = [];
  bool _isLoadingStats = false;

  @override
  void initState() {
    super.initState();
    _loadStatistics();
    _loadAttendanceWithNames();
    _loadCameraInfo();
  }

  Future<void> _loadCameraInfo() async {
    await CameraInfoService.initialize();
    setState(() {}); // Refresh UI after loading camera info
  }

  Future<void> _loadStatistics() async {
    setState(() {
      _isLoadingStats = true;
    });

    try {
      final stats = await context.read<GuardViewModel>().getStatistics();
      setState(() {
        _statistics = stats;
      });
    } catch (e) {
      print('Error loading statistics: $e');
    } finally {
      setState(() {
        _isLoadingStats = false;
      });
    }
  }

  Future<void> _loadAttendanceWithNames() async {
    try {
      final attendance =
          await context.read<GuardViewModel>().getAttendanceWithNames();
      setState(() {
        _attendanceWithNames = attendance;
      });
    } catch (e) {
      print('Error loading attendance: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Debug - Local Storage'),
        backgroundColor: Colors.purple[600],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: () {
              context.read<GuardViewModel>().loadGuards();
              _loadStatistics();
              _loadAttendanceWithNames();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Data refreshed')),
              );
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              switch (value) {
                case 'export':
                  await _exportData();
                  break;
                case 'clear_all':
                  await _clearAllData();
                  break;
                case 'clear_guards':
                  await _clearGuardsOnly();
                  break;
                case 'clear_attendance':
                  await _clearAttendanceOnly();
                  break;
                case 'reset_detection':
                  _resetFaceDetection();
                  break;
                case 'toggle_mock':
                  _toggleMockDetection();
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    Icon(Icons.download),
                    SizedBox(width: 8),
                    Text('Export Data'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'reset_detection',
                child: Row(
                  children: [
                    Icon(Icons.refresh, color: Colors.blue),
                    SizedBox(width: 8),
                    Text('Reset Face Detection'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'toggle_mock',
                child: Row(
                  children: [
                    Icon(Icons.face, color: Colors.green),
                    SizedBox(width: 8),
                    Text('Toggle Mock Detection'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'clear_guards',
                child: Row(
                  children: [
                    Icon(Icons.people_outline, color: Colors.orange),
                    SizedBox(width: 8),
                    Text('Clear Guards Only'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'clear_attendance',
                child: Row(
                  children: [
                    Icon(Icons.access_time, color: Colors.orange),
                    SizedBox(width: 8),
                    Text('Clear Attendance Only'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'clear_all',
                child: Row(
                  children: [
                    Icon(Icons.clear_all, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Clear All Data'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Consumer<GuardViewModel>(
        builder: (context, viewModel, child) {
          return SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Device Info
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Device Information',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text('Device ID: ${viewModel.deviceId ?? "Unknown"}'),
                        Text('Storage: SharedPreferences (Local)'),
                        Text(
                            'Status: ${viewModel.isInitialized ? "Initialized" : "Not Initialized"}'),
                        Text('Mode: Real Data Only (No Samples)'),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 16),

                // Camera Information
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Camera Information',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        _buildCameraInfo(),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 16),

                // Real-time Format Monitoring
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Real-time Format Monitoring',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Shows current camera format being used during face detection',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        SizedBox(height: 12),
                        FormatHistoryViewer(),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 16),

                // Enhanced ML Kit Detection Status
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Face Detection Status',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        _buildEnhancedDetectionStatus(),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 16),

                // Statistics
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Statistics',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (_isLoadingStats) ...[
                              SizedBox(width: 8),
                              SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                            'Total Guards: ${_statistics['guards_count'] ?? 0}'),
                        Text(
                            'Total Records: ${_statistics['total_records'] ?? 0}'),
                        Text('Check-ins: ${_statistics['check_ins'] ?? 0}'),
                        Text('Check-outs: ${_statistics['check_outs'] ?? 0}'),
                        if (_statistics['last_activity'] != null)
                          Text(
                              'Last Activity: ${_formatDateTime(_statistics['last_activity'])}'),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 16),

                // Guards List
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Registered Guards',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        if (viewModel.guards.isEmpty)
                          Container(
                            padding: EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey[300]!),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.info_outline,
                                    color: Colors.grey[600]),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'No guards registered yet. Use "Register New Guard" to add guards.',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ...viewModel.guards.map((guard) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CircleAvatar(
                                  child: Text(guard.guardId
                                      .substring(guard.guardId.length - 2)),
                                  backgroundColor: Colors.blue[100],
                                ),
                                title: Text(guard.name),
                                subtitle: Text('ID: ${guard.guardId}'),
                                trailing: Text(
                                  guard.createdAt != null
                                      ? '${guard.createdAt!.day}/${guard.createdAt!.month}'
                                      : 'Unknown',
                                  style: TextStyle(fontSize: 12),
                                ),
                              )),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 16),

                // Recent Attendance
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Recent Attendance',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        if (_attendanceWithNames.isEmpty)
                          Container(
                            padding: EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey[300]!),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.info_outline,
                                    color: Colors.grey[600]),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'No attendance records yet. Guards need to check in/out to create records.',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ..._attendanceWithNames
                              .take(5)
                              .map((record) => ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: Icon(
                                      record['action'] == 'in'
                                          ? Icons.login
                                          : Icons.logout,
                                      color: record['action'] == 'in'
                                          ? Colors.green
                                          : Colors.orange,
                                    ),
                                    title:
                                        Text(record['guard_name'] ?? 'Unknown'),
                                    subtitle: Text(
                                        '${record['action'].toString().toUpperCase()} - ${record['guard_id']}'),
                                    trailing: Text(
                                      _formatTime(record['timestamp']),
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  )),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _resetFaceDetection() {
    FaceDetectionService.resetProcessingState();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Face detection state reset'),
        backgroundColor: Colors.blue,
      ),
    );
    setState(() {}); // Refresh UI
  }

  void _toggleMockDetection() {
    final currentStatus = FaceDetectionService.getDetectionStatus();
    final mockEnabled = currentStatus['mock_detection_enabled'] as bool;

    FaceDetectionService.setMockDetectionEnabled(!mockEnabled);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text('Mock detection ${!mockEnabled ? 'enabled' : 'disabled'}'),
        backgroundColor: !mockEnabled ? Colors.green : Colors.orange,
      ),
    );
    setState(() {}); // Refresh UI
  }

  Future<void> _exportData() async {
    try {
      final data = await context.read<GuardViewModel>().exportData();
      final jsonString = JsonEncoder.withIndent('  ').convert(data);

      // Show export dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Export Data'),
          content: SingleChildScrollView(
            child: SelectableText(
              jsonString,
              style: TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _clearAllData() async {
    final confirmed = await _showConfirmDialog(
      'Clear All Data',
      'This will permanently delete all guards and attendance records. Are you sure?',
      'Clear All',
    );

    if (confirmed == true) {
      await context.read<GuardViewModel>().clearAllData();
      _loadStatistics();
      _loadAttendanceWithNames();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('All data cleared')),
      );
    }
  }

  Future<void> _clearGuardsOnly() async {
    final confirmed = await _showConfirmDialog(
      'Clear Guards Data',
      'This will permanently delete all registered guards (but keep attendance records). Are you sure?',
      'Clear Guards',
    );

    if (confirmed == true) {
      await context.read<GuardViewModel>().clearGuardsOnly();
      _loadStatistics();
      _loadAttendanceWithNames();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Guards data cleared')),
      );
    }
  }

  Future<void> _clearAttendanceOnly() async {
    final confirmed = await _showConfirmDialog(
      'Clear Attendance Data',
      'This will permanently delete all attendance records (but keep registered guards). Are you sure?',
      'Clear Attendance',
    );

    if (confirmed == true) {
      await context.read<GuardViewModel>().clearAttendanceOnly();
      _loadStatistics();
      _loadAttendanceWithNames();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Attendance data cleared')),
      );
    }
  }

  Future<bool?> _showConfirmDialog(
      String title, String content, String actionText) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(actionText),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(String? dateTimeString) {
    if (dateTimeString == null) return 'Unknown';
    try {
      final dateTime = DateTime.parse(dateTimeString);
      return '${dateTime.day}/${dateTime.month} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Invalid date';
    }
  }

  String _formatTime(String? dateTimeString) {
    if (dateTimeString == null) return 'Unknown';
    try {
      final dateTime = DateTime.parse(dateTimeString);
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Invalid';
    }
  }

  Widget _buildCameraInfo() {
    final cameraInfo = CameraInfoService.cameraInfo;

    if (cameraInfo == null) {
      return Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: Colors.grey[600]),
            SizedBox(width: 8),
            Text(
              'Camera information not loaded. Tap refresh to load.',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    final cameras = cameraInfo['cameras'] as List;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Summary
        Text('Platform: ${cameraInfo['platform']}'),
        Text('Cameras Found: ${cameraInfo['camera_count']}'),
        Text('Compatibility: ${CameraInfoService.getFormatCompatibility()}'),

        SizedBox(height: 12),

        // Known Issues
        Text(
          'Known Issues:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 4),
        ...CameraInfoService.getKnownIssues().map((issue) => Padding(
              padding: EdgeInsets.only(left: 8, bottom: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: TextStyle(color: Colors.orange)),
                  Expanded(
                    child: Text(
                      issue,
                      style: TextStyle(
                        fontSize: 12,
                        color: issue.contains('No known')
                            ? Colors.green[700]
                            : Colors.orange[700],
                      ),
                    ),
                  ),
                ],
              ),
            )),

        SizedBox(height: 12),

        // Detailed Camera Info
        ExpansionTile(
          title: Text(
            'Detailed Camera Information',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          children: cameras
              .map<Widget>((camera) => _buildCameraDetails(camera))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildCameraDetails(Map<String, dynamic> camera) {
    final hasError = camera['error'] != null;

    return Container(
      margin: EdgeInsets.symmetric(vertical: 4, horizontal: 16),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: hasError ? Colors.red[50] : Colors.blue[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: hasError ? Colors.red[200]! : Colors.blue[200]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Camera Header
          Row(
            children: [
              Icon(
                camera['lens_direction'].toString().contains('front')
                    ? Icons.camera_front
                    : Icons.camera_rear,
                size: 16,
                color: hasError ? Colors.red[700] : Colors.blue[700],
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${camera['name']} (${camera['lens_direction'].toString().split('.').last})',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: hasError ? Colors.red[800] : Colors.blue[800],
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 8),

          if (hasError) ...[
            // Error Information
            Text(
              'Error: ${camera['error']}',
              style: TextStyle(
                color: Colors.red[700],
                fontSize: 12,
              ),
            ),
          ] else ...[
            // Detailed Information
            _buildDetailRow(
                'Sensor Orientation', '${camera['sensor_orientation']}°'),
            _buildDetailRow('Preview Size',
                '${camera['preview_size']['width']} x ${camera['preview_size']['height']}'),

            // Supported Formats
            SizedBox(height: 4),
            Text(
              'Supported Formats:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            Wrap(
              spacing: 4,
              runSpacing: 2,
              children: (camera['supported_formats'] as List<String>)
                  .map(
                    (format) => Container(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _getFormatColor(format),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        format,
                        style: TextStyle(fontSize: 10, color: Colors.white),
                      ),
                    ),
                  )
                  .toList(),
            ),

            // Zoom Support
            SizedBox(height: 4),
            _buildDetailRow('Zoom Range',
                '${camera['zoom_support']['min_zoom']}x - ${camera['zoom_support']['max_zoom']}x'),

            // Other Features
            SizedBox(height: 4),
            Text(
              'Features: ${(camera['exposure_modes'] as List).join(', ')} exposure, ${(camera['focus_modes'] as List).join(', ')} focus',
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
          Text(
            value,
            style: TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }

  Color _getFormatColor(String format) {
    // Color code formats based on ML Kit compatibility
    if (format.contains('YUV') || format.contains('420')) {
      return Colors.orange; // Potentially problematic
    } else if (format.contains('NV21') || format.contains('BGRA')) {
      return Colors.green; // Good compatibility
    } else if (format.contains('JPEG')) {
      return Colors.blue; // Standard format
    } else {
      return Colors.grey; // Unknown
    }
  }

  Widget _buildEnhancedDetectionStatus() {
    final detectionStatus = FaceDetectionService.getDetectionStatus();
    final formatInfo = FaceDetectionService.getFormatConversionInfo();
    final supportedFormats = FaceDetectionService.getSupportedMLKitFormats();
    final performanceStats = FaceDetectionService.getPerformanceStats();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Service Status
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
              Text(
                'Service Status',
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.blue[800]),
              ),
              SizedBox(height: 8),
              _buildStatusRow('Face Detector',
                  detectionStatus['face_detector_initialized']),
              _buildStatusRow('TensorFlow Interpreter',
                  detectionStatus['interpreter_initialized']),
              _buildStatusRow(
                  'Service Ready', detectionStatus['service_ready']),
              _buildStatusRow(
                  'Mock Detection', detectionStatus['mock_detection_enabled']),
            ],
          ),
        ),

        SizedBox(height: 12),

        // Performance Statistics
        Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.green[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.green[200]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Performance Statistics',
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.green[800]),
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            'Total Frames: ${performanceStats['total_frames_processed']}',
                            style: TextStyle(fontSize: 12)),
                        Text(
                            'Successful: ${performanceStats['successful_detections']}',
                            style: TextStyle(fontSize: 12)),
                        Text('Timeouts: ${performanceStats['timeout_count']}',
                            style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            'Conversion Errors: ${performanceStats['conversion_errors']}',
                            style: TextStyle(fontSize: 12)),
                        Text(
                            'Success Rate: ${performanceStats['success_rate_percentage'].toStringAsFixed(1)}%',
                            style: TextStyle(fontSize: 12)),
                        Text(
                            'Consecutive Failures: ${performanceStats['consecutive_failures']}',
                            style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        SizedBox(height: 12),

        // Format Support
        Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange[200]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Format Conversion Support',
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.orange[800]),
              ),
              SizedBox(height: 8),
              _buildStatusRow('YUV420 Conversion',
                  formatInfo['yuv420_conversion_available']),
              _buildStatusRow(
                  'NV21 Native Support', formatInfo['nv21_native_support']),
              _buildStatusRow(
                  'BGRA8888 Support', formatInfo['bgra8888_support']),
              _buildStatusRow(
                  'Automatic Fallback', formatInfo['automatic_fallback']),
              _buildStatusRow('Mock Detection Available',
                  formatInfo['mock_detection_available']),
              if (formatInfo['mock_detection_active'] == true)
                Container(
                  margin: EdgeInsets.only(top: 8),
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green[100],
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.green[300]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle,
                          color: Colors.green[700], size: 16),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Mock Detection Active - Face detection is working with simulated faces',
                          style: TextStyle(
                            color: Colors.green[700],
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        SizedBox(height: 12),

        // Supported ML Kit Formats
        ExpansionTile(
          title: Text(
            'Supported ML Kit Formats',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12),
              margin: EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: supportedFormats
                    .map((format) => Container(
                          padding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.blue[100],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            format.split('.').last,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.blue[800],
                              fontFamily: 'monospace',
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusRow(String label, bool status) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            status ? Icons.check_circle : Icons.cancel,
            size: 16,
            color: status ? Colors.green : Colors.red,
          ),
          SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(fontSize: 13),
          ),
          Spacer(),
          Text(
            status ? 'Ready' : 'Not Available',
            style: TextStyle(
              fontSize: 12,
              color: status ? Colors.green[700] : Colors.red[700],
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
