class Guard {
  final String guardId;
  final String name;
  final String deviceId;
  final List<double>? embedding;
  final DateTime? createdAt;

  Guard({
    required this.guardId,
    required this.name,
    required this.deviceId,
    this.embedding,
    this.createdAt,
  });

  factory Guard.fromJson(Map<String, dynamic> json) {
    return Guard(
      guardId: json['guard_id'],
      name: json['name'],
      deviceId: json['device_id'],
      embedding: json['embedding'] != null
          ? List<double>.from(json['embedding'])
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'guard_id': guardId,
      'name': name,
      'device_id': deviceId,
      'embedding': embedding,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
