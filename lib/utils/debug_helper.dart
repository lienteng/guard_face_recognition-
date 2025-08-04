class DebugHelper {
  static void logCameraInfo() {
    print('📷 Camera capture completed successfully');
    print('🔍 Face detection will be processed');
  }

  static void logGuardRegistration(String guardId, String name) {
    print('👤 Registering guard: $name ($guardId)');
  }

  static void logFaceVerification(String guardId, double similarity) {
    print(
        '🔐 Face verification for $guardId: ${(similarity * 100).toStringAsFixed(1)}%');
  }

  static void logAttendance(String guardId, String action) {
    print('📝 Attendance recorded: $guardId - ${action.toUpperCase()}');
  }

  static void logSystemStatus(String deviceId, int guardsCount) {
    print('🏠 System Status:');
    print('   Device ID: $deviceId');
    print('   Guards Count: $guardsCount');
    print('   Storage: SharedPreferences (Local)');
  }
}
