import 'package:dio/dio.dart';
import 'dart:io';

class AudDService {
  // 🚨 IMPORTANT: Replace with your actual AudD API Token
  static const String _apiToken = 'c8aa001cf42df8f5fc2447e13f857149';
  static const String _baseUrl = 'https://api.audd.io/';

  /// Sends the recorded audio file to the AudD API for recognition.
  Future<Map<String, dynamic>> recognizeSong(String audioFilePath) async {
    final dio = Dio();

    // 1. Prepare the request data
    FormData formData = FormData.fromMap({
      'api_token': _apiToken,
      'file': await MultipartFile.fromFile(
        audioFilePath,
        filename: 'audio_snippet.m4a', // Name of the file in the request
      ),
      // Request links to streaming services for the result screen
      'return': 'apple_music,spotify,youtube',
    });

    try {
      // 2. Make the POST request
      final response = await dio.post(_baseUrl, data: formData);

      // 3. Check for successful response status
      if (response.statusCode == 200) {
        final data = response.data;

        if (data['status'] == 'success') {
          final result = data['result'];

          if (result != null && result is Map) {
            // Song found! Extract key details
            // Delete file after successful upload
            try {
              if (audioFilePath.isNotEmpty) {
                await File(audioFilePath).delete();
              }
            } catch (deleteError) {
              // Ignore file deletion errors
            }
            return {
              'success': true,
              'title': result['title'] ?? 'Unknown Title',
              'artist': result['artist'] ?? 'Unknown Artist',
              'albumArt': result['spotify']?['album']?['images']?[0]?['url'],
              'spotifyUrl': result['spotify']?['external_urls']?['spotify'],
              'youtubeUrl': result['youtube']?['url'],
            };
          } else {
            // AudD returned 'success' but no song was identified
            // Delete file after upload
            try {
              if (audioFilePath.isNotEmpty) {
                await File(audioFilePath).delete();
              }
            } catch (deleteError) {
              // Ignore file deletion errors
            }
            return {
              'success': false,
              'error': 'No song identified. Try louder or closer to music.',
            };
          }
        } else {
          // AudD returned an error status (e.g., API token invalid, usage limit reached)
          // Delete file after upload
          try {
            if (audioFilePath.isNotEmpty) {
              await File(audioFilePath).delete();
            }
          } catch (deleteError) {
            // Ignore file deletion errors
          }
          return {
            'success': false,
            'error': data['error'] ?? 'AudD API failure.',
          };
        }
      } else {
        // HTTP request failed
        // Delete file
        try {
          if (audioFilePath.isNotEmpty) {
            await File(audioFilePath).delete();
          }
        } catch (deleteError) {
          // Ignore file deletion errors
        }
        return {
          'success': false,
          'error': 'HTTP error: ${response.statusCode}',
        };
      }
    } on DioException catch (e) {
      // Network or other DIO related errors
      // Delete file before returning error
      try {
        if (audioFilePath.isNotEmpty) {
          await File(audioFilePath).delete();
        }
      } catch (deleteError) {
        // Ignore file deletion errors
      }
      return {
        'success': false,
        'error': 'Network error or bad request: ${e.message}',
      };
    } catch (e) {
      // Any other unexpected errors
      try {
        if (audioFilePath.isNotEmpty) {
          await File(audioFilePath).delete();
        }
      } catch (deleteError) {
        // Ignore file deletion errors
      }
      return {
        'success': false,
        'error': 'Unexpected error: ${e.toString()}',
      };
    }
  }
}
