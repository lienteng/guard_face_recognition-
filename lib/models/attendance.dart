class Attendance {
  final int? id;
  final String guardId;
  final String deviceId;
  final DateTime timestamp;
  final String action; // 'in' or 'out'

  Attendance({
    this.id,
    required this.guardId,
    required this.deviceId,
    required this.timestamp,
    required this.action,
  });

  factory Attendance.fromJson(Map<String, dynamic> json) {
    return Attendance(
      id: json['id'],
      guardId: json['guard_id'],
      deviceId: json['device_id'],
      timestamp: DateTime.parse(json['timestamp']),
      action: json['action'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'guard_id': guardId,
      'device_id': deviceId,
      'timestamp': timestamp.toIso8601String(),
      'action': action,
    };
  }
}
