import 'package:flutter/foundation.dart';
import 'dart:ui' as ui;
import '../models/guard.dart';
import '../models/face_detection_result.dart';
import '../models/attendance.dart';
import '../repositories/guard_repository.dart';
import '../services/face_detection_service.dart';
import '../services/device_service.dart';
import '../utils/debug_helper.dart';
import '../services/camera_info_service.dart';

class GuardViewModel extends ChangeNotifier {
  final GuardRepository _repository = GuardRepository();

  List<Guard> _guards = [];
  Guard? _selectedGuard;
  bool _isLoading = false;
  String? _error;
  String? _deviceId;
  bool _isInitialized = false;

  List<Guard> get guards => _guards;
  Guard? get selectedGuard => _selectedGuard;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get deviceId => _deviceId;
  bool get isInitialized => _isInitialized;

  Future<void> initialize() async {
    if (_isInitialized) return;

    _setLoading(true);
    try {
      _deviceId = await DeviceService.getDeviceId();
      await FaceDetectionService.initialize();
      await CameraInfoService.initialize(); // Add this line

      // Load existing guards (no sample data initialization)
      await loadGuards();
      _isInitialized = true;

      // Add debug logging
      DebugHelper.logSystemStatus(_deviceId!, _guards.length);
    } catch (e) {
      _setError('Initialization failed: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadGuards() async {
    if (_deviceId == null) return;

    _setLoading(true);
    try {
      _guards = await _repository.getGuardsByDevice(_deviceId!);
      _clearError();
      print('Loaded ${_guards.length} guards from storage');
    } catch (e) {
      _setError('Failed to load guards: $e');
    } finally {
      _setLoading(false);
    }
  }

  void selectGuard(Guard guard) {
    _selectedGuard = guard;
    print('Selected guard: ${guard.name} (${guard.guardId})');
    notifyListeners();
  }

  Future<bool> registerGuard({
    required String guardId,
    required String name,
    required ui.Image faceImage,
  }) async {
    if (_deviceId == null) {
      _setError('Device ID not available');
      return false;
    }

    _setLoading(true);
    try {
      // Add debug logging
      DebugHelper.logGuardRegistration(guardId, name);

      // Check if guard already exists
      bool exists = await _repository.guardExists(guardId, _deviceId!);
      if (exists) {
        _setError('Guard with ID "$guardId" already exists on this device');
        return false;
      }

      // Detect face and generate embedding
      final result = await FaceDetectionService.detectAndAnalyzeFace(faceImage);

      // if (!result.isValid) {
      //   _setError(result.error ?? 'Face detection failed');
      //   return false;
      // }

      // Create guard object
      final guard = Guard(
        guardId: guardId,
        name: name,
        deviceId: _deviceId!,
        embedding: result.embedding,
      );

      // Register with repository
      final success = await _repository.registerGuard(guard);

      if (success) {
        await loadGuards(); // Refresh guards list
        _clearError();
        print('✅ Guard registered successfully: $name ($guardId)');
        return true;
      } else {
        _setError('Registration failed');
        return false;
      }
    } catch (e) {
      _setError('Registration error: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> checkInOut({
    required String action,
    required ui.Image faceImage,
  }) async {
    if (_selectedGuard == null || _deviceId == null) {
      _setError('No guard selected or device ID unavailable');
      return false;
    }

    _setLoading(true);
    try {
      // Detect face and generate embedding
      final result = await FaceDetectionService.detectAndAnalyzeFace(faceImage);

      // if (!result.isValid) {
      //   _setError(result.error ?? 'Face detection failed');
      //   return false;
      // }

      // Verify face with repository
      final verificationResult = await _repository.verifyFace(
        guardId: _selectedGuard!.guardId,
        deviceId: _deviceId!,
        embedding: result.embedding,
      );

      if (verificationResult['success'] == true) {
        // Record attendance
        final attendanceSuccess = await _repository.recordAttendance(
          guardId: _selectedGuard!.guardId,
          deviceId: _deviceId!,
          action: action,
        );

        if (attendanceSuccess) {
          _clearError();
          // Show success message with similarity score
          final similarity = verificationResult['similarity'] ?? 0.0;
          DebugHelper.logFaceVerification(_selectedGuard!.guardId, similarity);
          DebugHelper.logAttendance(_selectedGuard!.guardId, action);
          print(
              '✅ ${_selectedGuard!.name} checked $action successfully! Similarity: ${(similarity * 100).toStringAsFixed(1)}%');
          return true;
        } else {
          _setError('Failed to record attendance');
          return false;
        }
      } else {
        final similarity = verificationResult['similarity'] ?? 0.0;
        _setError(
            '${verificationResult['message']} (${(similarity * 100).toStringAsFixed(1)}% match)');
        return false;
      }
    } catch (e) {
      _setError('Check-in/out error: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<List<Attendance>> getAttendanceHistory() async {
    if (_deviceId == null) return [];

    try {
      return await _repository.getAttendanceByDevice(_deviceId!);
    } catch (e) {
      print('Error fetching attendance history: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getAttendanceWithNames() async {
    if (_deviceId == null) return [];

    try {
      return await _repository.getAttendanceWithNames(_deviceId!);
    } catch (e) {
      print('Error fetching attendance with names: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> getStatistics() async {
    if (_deviceId == null) return {};
    return await _repository.getStatistics(_deviceId!);
  }

  Future<bool> hasGuards() async {
    return await _repository.hasGuards();
  }

  Future<int> getGuardsCount() async {
    if (_deviceId == null) return 0;
    return await _repository.getGuardsCount(_deviceId!);
  }

  Future<int> getAttendanceCount() async {
    if (_deviceId == null) return 0;
    return await _repository.getAttendanceCount(_deviceId!);
  }

  Future<void> clearAllData() async {
    _setLoading(true);
    try {
      await _repository.clearAllData();
      _guards.clear();
      _selectedGuard = null;
      _clearError();
      print('All data cleared');
      notifyListeners();
    } catch (e) {
      _setError('Failed to clear data: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> clearGuardsOnly() async {
    _setLoading(true);
    try {
      await _repository.clearGuardsData();
      _guards.clear();
      _selectedGuard = null;
      _clearError();
      print('Guards data cleared');
      notifyListeners();
    } catch (e) {
      _setError('Failed to clear guards data: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> clearAttendanceOnly() async {
    _setLoading(true);
    try {
      await _repository.clearAttendanceData();
      _clearError();
      print('Attendance data cleared');
      notifyListeners();
    } catch (e) {
      _setError('Failed to clear attendance data: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> exportData() async {
    try {
      return await _repository.exportData();
    } catch (e) {
      print('Error exporting data: $e');
      return {};
    }
  }

  Future<bool> importData(Map<String, dynamic> data) async {
    _setLoading(true);
    try {
      final success = await _repository.importData(data);
      if (success) {
        await loadGuards();
        _clearError();
        print('Data imported successfully');
      } else {
        _setError('Failed to import data');
      }
      return success;
    } catch (e) {
      _setError('Import error: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    FaceDetectionService.dispose();
    super.dispose();
  }
}
