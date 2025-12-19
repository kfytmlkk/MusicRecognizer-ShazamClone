// lib/main.dart

import 'package:flutter/material.dart';
import 'package:my_app/utils/permission_utils.dart';
import 'package:my_app/services/audio_recorder_service.dart';
import 'package:my_app/services/audd_service.dart';

class MainRecognitionScreen extends StatefulWidget {
  const MainRecognitionScreen({super.key});

  @override
  State<MainRecognitionScreen> createState() => _MainRecognitionScreenState();
}

class _MainRecognitionScreenState extends State<MainRecognitionScreen>
    with SingleTickerProviderStateMixin {
  // --- UI STATE VARIABLES ---
  String _statusMessage = 'Tap to Listen';
  bool _isListening = false;
  Map<String, dynamic>? _lastResult;

  // Variables for the pulsating animation on the button
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    // Setup for the pulsating animation (will be started/stopped based on listening state)
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  // Audio recorder instance to manage lifecycle
  AudioRecorderService? _audioRecorderService;

  @override
  void dispose() {
    _animationController.dispose();
    // Clean up audio recorder if it exists
    _audioRecorderService?.dispose();
    super.dispose();
  }

  // Main recognition function that handles permissions, recording, and API call
  void _startRecognition() async {

    // 1. Request microphone permission
    final hasPermission = await PermissionUtils.requestMicrophonePermission();
    if (!hasPermission) {
      setState(() {
        _statusMessage = 'Microphone permission denied. Please enable in settings.';
      });
      return;
    }

    // 2. Start recording
    setState(() {
      _isListening = true;
      _statusMessage = 'Listening... (0/8 seconds)';
    });
    
    // Start the pulsating animation
    _animationController.repeat(reverse: true);

    _audioRecorderService = AudioRecorderService();
    
    // Start countdown timer to show progress
    final timer = Stream.periodic(const Duration(seconds: 1), (i) => i + 1)
        .take(8)
        .listen((second) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Listening... ($second/8 seconds)';
        });
      }
    });

    final audioFilePath = await _audioRecorderService!.recordAndStop(durationSeconds: 8);
    
    // Cancel timer and update UI immediately when recording stops
    timer.cancel();
    
    // Stop the pulsating animation
    _animationController.stop();
    _animationController.reset();
    
    if (mounted) {
      setState(() {
        _isListening = false;
        _statusMessage = 'Recording complete! Processing...';
      });
    }

    if (audioFilePath == null) {
      if (mounted) {
        setState(() {
          _isListening = false;
          _statusMessage = 'Recording failed. Tap to try again.';
        });
      }
      // Make sure animation is stopped
      _animationController.stop();
      _animationController.reset();
      return;
    }

    // 3. Recognize the song
    if (mounted) {
      setState(() {
        _statusMessage = 'Recognizing song...';
      });
    }

    try {
      final auddService = AudDService();
      final result = await auddService.recognizeSong(audioFilePath);

      if (!mounted) return;

      setState(() {
        _isListening = false;
        if (result['success'] == true) {
          _statusMessage = 'Found: ${result['artist']} - ${result['title']}';
          _lastResult = result;
        } else {
          // Show error message from API
          final errorMsg = result['error'] ?? 'Could not identify song.';
          _statusMessage = errorMsg;
          _lastResult = null;
        }
      });
    } catch (e) {
      // Handle any errors during recognition
      if (!mounted) return;
      
      setState(() {
        _isListening = false;
        _statusMessage = 'Error: ${e.toString()}. Tap to try again.';
        _lastResult = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Dark background
      appBar: AppBar(
        title: const Text('Music Recognizer'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          // Button to navigate to History Screen (Phase 3)
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('History feature coming soon')),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            // 1. Status Message
            Text(
              _statusMessage,
              style: const TextStyle(
                fontSize: 20,
                color: Colors.white70,
                fontWeight: FontWeight.w300,
              ),
              textAlign: TextAlign.center,
            ),
            
            // Show album art and song details if song was found
            if (_lastResult != null && _lastResult!['success'] == true) ...[
              const SizedBox(height: 30),
              // Album Art
              if (_lastResult!['albumArt'] != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    _lastResult!['albumArt'],
                    width: 200,
                    height: 200,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 200,
                      height: 200,
                      color: Colors.grey[800],
                      child: const Icon(Icons.music_note, size: 80, color: Colors.white54),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              // Song Title
              Text(
                _lastResult!['title'] ?? 'Unknown Title',
                style: const TextStyle(
                  fontSize: 24,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              // Artist Name
              Text(
                _lastResult!['artist'] ?? 'Unknown Artist',
                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.white70,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              // Streaming Links
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_lastResult!['spotifyUrl'] != null)
                    IconButton(
                      icon: const Icon(Icons.audiotrack, color: Colors.green),
                      onPressed: () {
                        // TODO: Implement url_launcher to open Spotify link
                      },
                      tooltip: 'Open in Spotify',
                    ),
                  if (_lastResult!['youtubeUrl'] != null)
                    IconButton(
                      icon: const Icon(Icons.play_circle, color: Colors.red),
                      onPressed: () {
                        // TODO: Implement url_launcher to open YouTube link
                      },
                      tooltip: 'Open in YouTube',
                    ),
                ],
              ),
              const SizedBox(height: 20),
            ],
            
            const SizedBox(height: 30),

            // 2. The Animated Recognition Button
            GestureDetector(
              onTap: _isListening ? null : _startRecognition,
              child: ScaleTransition(
                // Apply the pulsating effect only when listening
                scale: _isListening
                    ? _scaleAnimation
                    : const AlwaysStoppedAnimation(1.0),
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    // Change color based on listening state
                    color: _isListening
                        ? Colors.blue.shade800
                        : Colors.blue.shade600,
                    shape: BoxShape.circle,
                    boxShadow: _isListening
                        ? [
                            BoxShadow(
                              color: Colors.blue.shade800.withOpacity(0.5),
                              blurRadius: 20,
                              spreadRadius: 5,
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    // Change icon based on listening state
                    _isListening ? Icons.graphic_eq : Icons.mic,
                    color: Colors.white,
                    size: 80,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 100),

            // 3. App branding
            const Text(
              'Powered by AudD',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Music Recognizer App',
      theme: ThemeData(
        brightness: Brightness.dark, // Default to dark theme
      ),
      home: const MainRecognitionScreen(),
    );
  }
}
