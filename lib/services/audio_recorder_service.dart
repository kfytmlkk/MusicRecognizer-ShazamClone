import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:async';

class AudioRecorderService {
  final Record _audioRecorder = Record();
  String? _currentFilePath;

  /// Dispose of the recorder (call this when done with the service)
  Future<void> dispose() async {
    try {
      if (await _audioRecorder.isRecording()) {
        await _audioRecorder.stop();
      }
    } catch (e) {
      // Ignore errors during disposal
    }
  }

  Future<String?> recordAndStop({int durationSeconds = 8}) async {
    final hasPermission = await _audioRecorder.hasPermission();
    if (!hasPermission) {
      return null;
    }

    // Stop any existing recording first
    if (await _audioRecorder.isRecording()) {
      try {
        await _audioRecorder.stop();
        // Wait a bit to ensure recording is fully stopped
        await Future.delayed(const Duration(milliseconds: 200));
      } catch (e) {
        // Ignore errors when stopping existing recording
      }
    }

    final dir = await getTemporaryDirectory();
    _currentFilePath =
        '${dir.path}/${DateTime.now().millisecondsSinceEpoch}_snippet.m4a';

    try {
      // Start recording
      await _audioRecorder.start(path: _currentFilePath!);

      // Wait for the specified duration while recording
      await Future.delayed(Duration(seconds: durationSeconds));

      // Stop the recording after the duration
      String? recordedPath;
      if (await _audioRecorder.isRecording()) {
        try {
          recordedPath = await _audioRecorder.stop();
        } catch (e) {
          // If stop fails, use the original path
          recordedPath = _currentFilePath;
        }
      } else {
        recordedPath = _currentFilePath;
      }

      // Return the path to the recorded file
      return recordedPath;
    } catch (e) {
      // Ensure recording is stopped even if there's an error
      try {
        if (await _audioRecorder.isRecording()) {
          await _audioRecorder.stop();
        }
      } catch (stopError) {
        // Ignore stop errors
      }
      return null;
    }
  }

  Future<bool> isRecording() async {
    return await _audioRecorder.isRecording();
  }
}
