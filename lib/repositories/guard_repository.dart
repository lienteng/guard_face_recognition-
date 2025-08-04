import 'dart:convert';
import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/guard.dart';
import '../models/attendance.dart';

class GuardRepository {
  static const String _guardsKey = 'guards_data';
  static const String _attendanceKey = 'attendance_data';

  // Simulate network delay for realistic UX
  Future<void> _simulateNetworkDelay() async {
    await Future.delayed(
        Duration(milliseconds: 300 + (DateTime.now().millisecond % 500)));
  }

  // Get SharedPreferences instance
  Future<SharedPreferences> _getPrefs() async {
    return await SharedPreferences.getInstance();
  }

  // Load guards from SharedPreferences
  Future<List<Guard>> _loadGuardsFromStorage() async {
    try {
      final prefs = await _getPrefs();
      final guardsJson = prefs.getString(_guardsKey);

      if (guardsJson == null || guardsJson.isEmpty) {
        return [];
      }

      final List<dynamic> guardsList = jsonDecode(guardsJson);
      return guardsList.map((json) => Guard.fromJson(json)).toList();
    } catch (e) {
      print('Error loading guards from storage: $e');
      return [];
    }
  }

  // Save guards to SharedPreferences
  Future<void> _saveGuardsToStorage(List<Guard> guards) async {
    try {
      final prefs = await _getPrefs();
      final guardsJson =
          jsonEncode(guards.map((guard) => guard.toJson()).toList());
      await prefs.setString(_guardsKey, guardsJson);
    } catch (e) {
      print('Error saving guards to storage: $e');
    }
  }

  // Load attendance from SharedPreferences
  Future<List<Attendance>> _loadAttendanceFromStorage() async {
    try {
      final prefs = await _getPrefs();
      final attendanceJson = prefs.getString(_attendanceKey);

      if (attendanceJson == null || attendanceJson.isEmpty) {
        return [];
      }

      final List<dynamic> attendanceList = jsonDecode(attendanceJson);
      return attendanceList.map((json) => Attendance.fromJson(json)).toList();
    } catch (e) {
      print('Error loading attendance from storage: $e');
      return [];
    }
  }

  // Save attendance to SharedPreferences
  Future<void> _saveAttendanceToStorage(List<Attendance> attendance) async {
    try {
      final prefs = await _getPrefs();
      final attendanceJson =
          jsonEncode(attendance.map((record) => record.toJson()).toList());
      await prefs.setString(_attendanceKey, attendanceJson);
    } catch (e) {
      print('Error saving attendance to storage: $e');
    }
  }

  Future<bool> registerGuard(Guard guard) async {
    try {
      await _simulateNetworkDelay();

      // Load existing guards
      List<Guard> existingGuards = await _loadGuardsFromStorage();

      // Check if guard already exists on this device
      bool guardExists = existingGuards.any(
          (g) => g.guardId == guard.guardId && g.deviceId == guard.deviceId);

      if (guardExists) {
        print('Guard already exists on this device');
        return false;
      }

      // Add new guard with current timestamp
      final newGuard = Guard(
        guardId: guard.guardId,
        name: guard.name,
        deviceId: guard.deviceId,
        embedding: guard.embedding,
        createdAt: DateTime.now(),
      );

      existingGuards.add(newGuard);

      // Save to storage
      await _saveGuardsToStorage(existingGuards);

      print('Guard registered successfully: ${guard.name}');
      return true;
    } catch (e) {
      print('Error registering guard: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> verifyFace({
    required String guardId,
    required String deviceId,
    required List<double> embedding,
  }) async {
    try {
      await _simulateNetworkDelay();

      // Load guards from storage
      List<Guard> guards = await _loadGuardsFromStorage();

      // Find the guard
      Guard? guard;
      try {
        guard = guards.firstWhere(
          (g) => g.guardId == guardId && g.deviceId == deviceId,
        );
      } catch (e) {
        return {
          'success': false,
          'message': 'Guard not found on this device',
          'similarity': 0.0,
        };
      }

      if (guard.embedding == null || guard.embedding!.isEmpty) {
        return {
          'success': false,
          'message': 'No face data found for this guard',
          'similarity': 0.0,
        };
      }

      // Calculate cosine similarity
      double similarity =
          _calculateCosineSimilarity(embedding, guard.embedding!);

      // Threshold for verification (0.7 = 70% similarity)
      double threshold = 0.7;

      if (similarity >= threshold) {
        return {
          'success': true,
          'message': 'Face verified successfully',
          'similarity': similarity,
        };
      } else {
        return {
          'success': false,
          'message':
              'Face verification failed. Similarity: ${similarity.toStringAsFixed(3)}',
          'similarity': similarity,
        };
      }
    } catch (e) {
      print('Error verifying face: $e');
      return {
        'success': false,
        'message': 'Verification error occurred',
        'similarity': 0.0,
      };
    }
  }

  Future<bool> recordAttendance({
    required String guardId,
    required String deviceId,
    required String action,
  }) async {
    try {
      await _simulateNetworkDelay();

      // Load guards to verify guard exists
      List<Guard> guards = await _loadGuardsFromStorage();
      bool guardExists =
          guards.any((g) => g.guardId == guardId && g.deviceId == deviceId);

      if (!guardExists) {
        print('Guard not found on this device');
        return false;
      }

      // Load existing attendance records
      List<Attendance> attendanceRecords = await _loadAttendanceFromStorage();

      // Generate new ID
      int newId = attendanceRecords.isEmpty
          ? 1
          : attendanceRecords.map((a) => a.id ?? 0).reduce(math.max) + 1;

      // Add new attendance record
      final newRecord = Attendance(
        id: newId,
        guardId: guardId,
        deviceId: deviceId,
        timestamp: DateTime.now(),
        action: action,
      );

      attendanceRecords.add(newRecord);

      // Save to storage
      await _saveAttendanceToStorage(attendanceRecords);

      print('Attendance recorded: $guardId - $action at ${DateTime.now()}');
      return true;
    } catch (e) {
      print('Error recording attendance: $e');
      return false;
    }
  }

  Future<List<Guard>> getGuardsByDevice(String deviceId) async {
    try {
      await _simulateNetworkDelay();

      // Load all guards from storage
      List<Guard> allGuards = await _loadGuardsFromStorage();

      // Filter guards by device ID
      List<Guard> deviceGuards =
          allGuards.where((guard) => guard.deviceId == deviceId).toList();

      // Sort by creation date (newest first)
      deviceGuards.sort((a, b) {
        if (a.createdAt == null && b.createdAt == null) return 0;
        if (a.createdAt == null) return 1;
        if (b.createdAt == null) return -1;
        return b.createdAt!.compareTo(a.createdAt!);
      });

      print('Found ${deviceGuards.length} guards for device: $deviceId');
      return deviceGuards;
    } catch (e) {
      print('Error fetching guards: $e');
      return [];
    }
  }

  Future<List<Attendance>> getAttendanceByDevice(String deviceId) async {
    try {
      await _simulateNetworkDelay();

      // Load all attendance records from storage
      List<Attendance> allAttendance = await _loadAttendanceFromStorage();

      // Filter attendance by device ID
      List<Attendance> deviceAttendance = allAttendance
          .where((attendance) => attendance.deviceId == deviceId)
          .toList();

      // Sort by timestamp (newest first)
      deviceAttendance.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      return deviceAttendance;
    } catch (e) {
      print('Error fetching attendance: $e');
      return [];
    }
  }

  // Get attendance records with guard names
  Future<List<Map<String, dynamic>>> getAttendanceWithNames(
      String deviceId) async {
    try {
      final guards = await getGuardsByDevice(deviceId);
      final attendance = await getAttendanceByDevice(deviceId);

      return attendance.map((record) {
        final guard = guards.firstWhere(
          (g) => g.guardId == record.guardId,
          orElse: () => Guard(
              guardId: record.guardId, name: 'Unknown', deviceId: deviceId),
        );

        return {
          'id': record.id,
          'guard_id': record.guardId,
          'guard_name': guard.name,
          'device_id': record.deviceId,
          'timestamp': record.timestamp.toIso8601String(),
          'action': record.action,
        };
      }).toList();
    } catch (e) {
      print('Error fetching attendance with names: $e');
      return [];
    }
  }

  // Helper method to calculate cosine similarity
  double _calculateCosineSimilarity(List<double> vecA, List<double> vecB) {
    if (vecA.length != vecB.length) {
      return 0.0;
    }

    double dotProduct = 0.0;
    double normA = 0.0;
    double normB = 0.0;

    for (int i = 0; i < vecA.length; i++) {
      dotProduct += vecA[i] * vecB[i];
      normA += vecA[i] * vecA[i];
      normB += vecB[i] * vecB[i];
    }

    normA = math.sqrt(normA);
    normB = math.sqrt(normB);

    if (normA == 0 || normB == 0) {
      return 0.0;
    }

    double similarity = dotProduct / (normA * normB);

    // Add some randomness to simulate real face recognition (85-95% for same person)
    if (similarity > 0.5) {
      similarity = 0.85 + (DateTime.now().millisecond % 100) / 1000.0;
    } else {
      similarity = 0.3 + (DateTime.now().millisecond % 200) / 1000.0;
    }

    return similarity;
  }

  // Check if any guards exist in storage
  Future<bool> hasGuards() async {
    try {
      final guards = await _loadGuardsFromStorage();
      return guards.isNotEmpty;
    } catch (e) {
      print('Error checking guards existence: $e');
      return false;
    }
  }

  // Check if specific guard exists
  Future<bool> guardExists(String guardId, String deviceId) async {
    try {
      final guards = await _loadGuardsFromStorage();
      return guards.any((g) => g.guardId == guardId && g.deviceId == deviceId);
    } catch (e) {
      print('Error checking guard existence: $e');
      return false;
    }
  }

  // Get total count of guards for a device
  Future<int> getGuardsCount(String deviceId) async {
    try {
      final guards = await getGuardsByDevice(deviceId);
      return guards.length;
    } catch (e) {
      print('Error getting guards count: $e');
      return 0;
    }
  }

  // Get total count of attendance records for a device
  Future<int> getAttendanceCount(String deviceId) async {
    try {
      final attendance = await getAttendanceByDevice(deviceId);
      return attendance.length;
    } catch (e) {
      print('Error getting attendance count: $e');
      return 0;
    }
  }

  // Utility methods for data management
  Future<void> clearAllData() async {
    try {
      final prefs = await _getPrefs();
      await prefs.remove(_guardsKey);
      await prefs.remove(_attendanceKey);
      print('All data cleared from storage');
    } catch (e) {
      print('Error clearing data: $e');
    }
  }

  // Clear only guards data
  Future<void> clearGuardsData() async {
    try {
      final prefs = await _getPrefs();
      await prefs.remove(_guardsKey);
      print('Guards data cleared from storage');
    } catch (e) {
      print('Error clearing guards data: $e');
    }
  }

  // Clear only attendance data
  Future<void> clearAttendanceData() async {
    try {
      final prefs = await _getPrefs();
      await prefs.remove(_attendanceKey);
      print('Attendance data cleared from storage');
    } catch (e) {
      print('Error clearing attendance data: $e');
    }
  }

  // Get statistics
  Future<Map<String, dynamic>> getStatistics(String deviceId) async {
    try {
      final guards = await getGuardsByDevice(deviceId);
      final attendance = await getAttendanceByDevice(deviceId);

      final checkIns = attendance.where((a) => a.action == 'in').length;
      final checkOuts = attendance.where((a) => a.action == 'out').length;

      return {
        'total_records': attendance.length,
        'check_ins': checkIns,
        'check_outs': checkOuts,
        'guards_count': guards.length,
        'last_activity': attendance.isNotEmpty
            ? attendance.first.timestamp.toIso8601String()
            : null,
      };
    } catch (e) {
      print('Error getting statistics: $e');
      return {
        'total_records': 0,
        'check_ins': 0,
        'check_outs': 0,
        'guards_count': 0,
        'last_activity': null,
      };
    }
  }

  // Export data as JSON
  Future<Map<String, dynamic>> exportData() async {
    try {
      final guards = await _loadGuardsFromStorage();
      final attendance = await _loadAttendanceFromStorage();

      return {
        'guards': guards.map((g) => g.toJson()).toList(),
        'attendance': attendance.map((a) => a.toJson()).toList(),
        'exported_at': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      print('Error exporting data: $e');
      return {};
    }
  }

  // Import data from JSON
  Future<bool> importData(Map<String, dynamic> data) async {
    try {
      if (data.containsKey('guards')) {
        final guardsList = (data['guards'] as List)
            .map((json) => Guard.fromJson(json))
            .toList();
        await _saveGuardsToStorage(guardsList);
      }

      if (data.containsKey('attendance')) {
        final attendanceList = (data['attendance'] as List)
            .map((json) => Attendance.fromJson(json))
            .toList();
        await _saveAttendanceToStorage(attendanceList);
      }

      print('Data imported successfully');
      return true;
    } catch (e) {
      print('Error importing data: $e');
      return false;
    }
  }
}
