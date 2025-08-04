import 'package:flutter/material.dart';
import '../services/face_detection_service.dart';

class FaceDetectionTroubleshooter extends StatelessWidget {
  final VoidCallback? onRetry;

  const FaceDetectionTroubleshooter({
    Key? key,
    this.onRetry,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.all(16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        border: Border.all(color: Colors.orange[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.warning, color: Colors.orange[700], size: 24),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Face Detection Issues',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange[800],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            'If you\'re seeing "No Face Detected", try these solutions:',
            style: TextStyle(
              fontSize: 14,
              color: Colors.orange[700],
            ),
          ),
          SizedBox(height: 12),
          ..._buildTroubleshootingSteps(),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: Icon(Icons.refresh, size: 18),
                  label: Text('Retry Detection'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _showDetailedHelp(context),
                  icon: Icon(Icons.help_outline, size: 18),
                  label: Text('More Help'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildTroubleshootingSteps() {
    final steps = [
      '💡 Ensure good lighting on your face',
      '📱 Keep face centered in camera view',
      '📏 Maintain 30-60cm distance from camera',
      '👀 Look directly at the camera',
      '🕶️ Remove glasses or hat if needed',
    ];

    return steps
        .map((step) => Padding(
              padding: EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: TextStyle(color: Colors.orange[700])),
                  Expanded(
                    child: Text(
                      step,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange[700],
                      ),
                    ),
                  ),
                ],
              ),
            ))
        .toList();
  }

  void _showDetailedHelp(BuildContext context) {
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
                'Common Issues & Solutions:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              _buildHelpSection(
                '🚫 "No Face Detected"',
                [
                  'Improve lighting - avoid backlighting',
                  'Move closer to camera (30-60cm)',
                  'Center your face in the camera view',
                  'Remove glasses, hat, or mask',
                  'Look directly at the camera',
                ],
              ),
              _buildHelpSection(
                '⚠️ "Unknown landmark type" errors',
                [
                  'These are harmless warnings from ML Kit',
                  'Face detection should still work normally',
                  'The app automatically handles these errors',
                ],
              ),
              _buildHelpSection(
                '🔄 Format conversion issues',
                [
                  'Try switching between front/back camera',
                  'Restart the app if detection stops',
                  'Check camera permissions in settings',
                  'Close other apps using the camera',
                ],
              ),
              _buildHelpSection(
                '📱 Device-specific issues',
                [
                  'Update Google Play Services',
                  'Restart your device',
                  'Free up device memory',
                  'Check for app updates',
                ],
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

  Widget _buildHelpSection(String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        SizedBox(height: 4),
        ...items.map((item) => Padding(
              padding: EdgeInsets.only(left: 8, bottom: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: TextStyle(color: Colors.grey[600])),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                    ),
                  ),
                ],
              ),
            )),
        SizedBox(height: 12),
      ],
    );
  }
}
