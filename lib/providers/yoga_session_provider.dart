// ignore_for_file: unnecessary_import, unnecessary_null_comparison, unused_element

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import '../models/pose.dart';
import '../services/pose_service.dart';

class YogaSessionProvider extends ChangeNotifier {
  final PoseService _poseService = PoseService();
  List<Pose> _poses = [];
  int _currentPoseIndex = 0;
  bool _isPlaying = false;
  int _remainingSeconds = 0;
  Timer? _timer;
  late AudioPlayer _audioPlayer;
  late final AudioPlayer _backgroundPlayer;
  bool _isBackgroundMusicPlaying = false;
  bool _isMuted = false;
  double _backgroundMusicVolume = 0.3; // Default volume (30%)
  Timer? _poseTimer;
  bool _isLoading = true;
  String? _error;

  // Getters
  List<Pose> get poses => _poses;
  Pose? get currentPose => _poses.isNotEmpty ? _poses[_currentPoseIndex] : null;
  bool get isPlaying => _isPlaying;
  int get remainingSeconds => _remainingSeconds;
  double get progress => currentPose != null 
      ? 1 - (_remainingSeconds / currentPose!.duration)
      : 0.0;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get totalPoses => _poses.length;
  int get currentPoseNumber => _currentPoseIndex + 1;
  bool get isBackgroundMusicPlaying => _isBackgroundMusicPlaying;
  double get backgroundMusicVolume => _backgroundMusicVolume;
  bool get isMuted => _isMuted;

  // Initialize the session
  Future<void> initialize() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Initialize audio players
      _audioPlayer = AudioPlayer();
      _backgroundPlayer = AudioPlayer();
      
      // Set up background music event listeners
      _backgroundPlayer.eventStream.listen((event) {
        debugPrint('Background music event: $event');
        
        if (event.eventType == AudioEventType.complete) {
          debugPrint('Background music completed');
        } else if (event.logMessage != null && event.logMessage!.toLowerCase().contains('error')) {
          debugPrint('Background music error: ${event.logMessage}');
          _isBackgroundMusicPlaying = false;
          notifyListeners();
        }
      }, onError: (error) {
        debugPrint('Error in background music stream: $error');
        _isBackgroundMusicPlaying = false;
        notifyListeners();
      });
      
      // Set up background music
      try {
        await _initializeBackgroundMusic();
        debugPrint('Background music initialized successfully');
      } catch (e) {
        debugPrint('Error initializing background music: $e');
        _isBackgroundMusicPlaying = false;
        // Continue with initialization even if background music fails
      }
      
      // Load initial poses
      _poses = await _poseService.loadPoses();
      
      // Subscribe to pose updates
      _poseService.posesStream.listen((updatedPoses) {
        if (updatedPoses.isNotEmpty) {
          _handlePosesUpdated(updatedPoses);
        }
      });
      
      if (_poses.isNotEmpty) {
        _remainingSeconds = _poses.first.duration;
      }
      
      // Set up audio player event handlers
      _audioPlayer.eventStream.listen((event) {
        debugPrint('Audio player event: $event');
        
        // Handle different event types
        if (event.eventType == AudioEventType.complete) {
          debugPrint('Audio playback completed');
          // When audio completes, move to next pose if playing
          if (_isPlaying) {
            nextPose();
          }
        } else if (event.logMessage != null && event.logMessage!.toLowerCase().contains('error')) {
          // Check log message for error text as a fallback
          debugPrint('Audio player error: ${event.logMessage}');
          if (_isPlaying) {
            nextPose();
          }
        }
      }, onError: (error) {
        debugPrint('Error in audio player stream: $error');
        if (_isPlaying) {
          nextPose();
        }
      });
      
      _backgroundPlayer.eventStream.listen((event) {
        debugPrint('Background music event: $event');
        
        if (event.logMessage != null && event.logMessage!.toLowerCase().contains('error')) {
          debugPrint('Background music error: ${event.logMessage}');
          _isBackgroundMusicPlaying = false;
          notifyListeners();
        }
      }, onError: (error) {
        debugPrint('Error in background music stream: $error');
        _isBackgroundMusicPlaying = false;
        notifyListeners();
      });
    } catch (e) {
      _error = 'Failed to load poses: $e';
      debugPrint(_error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Handle updates to the poses list
  void _handlePosesUpdated(List<Pose> updatedPoses) {
    try {
      final currentPoseId = currentPose?.id;
      _poses = updatedPoses;
      
      // Try to maintain the current pose if it still exists
      if (currentPoseId != null) {
        final newIndex = _poses.indexWhere((p) => p.id == currentPoseId);
        if (newIndex != -1) {
          _currentPoseIndex = newIndex;
        } else if (_currentPoseIndex >= _poses.length) {
          // If current index is out of bounds, reset to last pose
          _currentPoseIndex = _poses.length - 1;
        }
      }
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error handling pose updates: $e');
    }
  }

  // Play/pause the session
  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      _pauseSession();
    } else {
      await _resumeSession();
    }
    notifyListeners();
  }

  // Resume the session
  Future<void> _resumeSession() async {
    _isPlaying = true;
    _startTimer();
    _startPoseTimer();
    await _playCurrentPoseAudio();
    notifyListeners();
  }

  // Pause the session
  void _pauseSession() {
    _isPlaying = false;
    _timer?.cancel();
    _poseTimer?.cancel();
    _audioPlayer.pause();
    notifyListeners();
  }

  // Move to the next pose
  Future<void> nextPose() async {
    if (_currentPoseIndex < _poses.length - 1) {
      _currentPoseIndex++;
      _remainingSeconds = _poses[_currentPoseIndex].duration;
      _startTimer();
      _startPoseTimer();
      await _playCurrentPoseAudio();
      notifyListeners();
    } else {
      // End of session
      _isPlaying = false;
      _timer?.cancel();
      _poseTimer?.cancel();
      _remainingSeconds = 0;
      notifyListeners();
    }
  }

  // Move to the previous pose
  Future<void> previousPose() async {
    if (_currentPoseIndex > 0) {
      _currentPoseIndex--;
      _remainingSeconds = _poses[_currentPoseIndex].duration;
      _startTimer();
      _startPoseTimer();
      await _playCurrentPoseAudio();
      notifyListeners();
    }
  }

  // Reset the current pose timer
  void _resetPoseTimer() {
    _remainingSeconds = currentPose?.duration ?? 0;
    _timer?.cancel();
    if (_isPlaying) {
      _startTimer();
    }
  }

  // Start the countdown timer for the current pose
  void _startTimer() {
    _timer?.cancel();
    _remainingSeconds = currentPose?.duration ?? 0;
    
    // Notify listeners to update the UI with the initial time
    notifyListeners();
    
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        _remainingSeconds--;
        notifyListeners();
      } else {
        // Move to next pose when timer reaches zero
        timer.cancel();
        if (_isPlaying) {
          nextPose();
        }
      }
    });
  }

  // Start the pose timer
  void _startPoseTimer() {
    _poseTimer?.cancel();
    if (currentPose == null) return;
    
    _poseTimer = Timer(Duration(seconds: currentPose!.duration), () {
      if (_isPlaying) {
        nextPose();
      }
    });
  }

  // Play audio for the current pose
  Future<void> _playCurrentPoseAudio() async {
    try {
      // Stop any currently playing audio
      await _audioPlayer.stop();
      
      // Create a new audio player instance
      _audioPlayer = AudioPlayer()
        ..setReleaseMode(ReleaseMode.stop);
      
      // Set up event listeners
      _audioPlayer.onPlayerComplete.listen((_) {
        debugPrint('Audio playback completed');
        // When audio completes, it means the pose duration has passed
        if (_isPlaying) {
          // Move to next pose automatically
          nextPose();
        }
      });
      
      _audioPlayer.onPlayerStateChanged.listen((state) {
        debugPrint('Audio player state changed: $state');
      });
      
      // Handle player logs for debugging
      _audioPlayer.onLog.listen((message) {
        debugPrint('Audio player log: $message');
      });
      
      // Get the audio file path
      String audioPath = currentPose!.audioPath;
      
      // For Windows, we need to handle audio files differently
      if (Platform.isWindows) {
        // Convert the asset path to a file path
        final file = File(audioPath);
        
        // Check if the file exists
        if (await file.exists()) {
          debugPrint('Playing audio file: ${file.path}');
          await _audioPlayer.play(DeviceFileSource(file.path));
        } else {
          debugPrint('Audio file not found: ${file.path}');
          // Try to load from assets as fallback
          try {
            final ByteData data = await rootBundle.load(audioPath);
            final Uint8List bytes = data.buffer.asUint8List();
            final tempDir = await getTemporaryDirectory();
            final tempFile = File('${tempDir.path}/temp_audio.mp3');
            await tempFile.writeAsBytes(bytes);
            
            debugPrint('Playing temporary audio file: ${tempFile.path}');
            await _audioPlayer.play(DeviceFileSource(tempFile.path));
          } catch (e) {
            debugPrint('Error loading audio from assets: $e');
            _startTimer();
          }
        }
      } else {
        // For other platforms, use the asset player
        debugPrint('Playing audio asset: $audioPath');
        await _audioPlayer.play(AssetSource(audioPath));
      }
      
      // If we're playing, start the timer
      if (_isPlaying) {
        _startTimer();
      }
    } catch (e) {
      debugPrint('Error in _playCurrentPoseAudio: $e');
      // If there's an error, still start the timer to ensure the pose changes
      if (_isPlaying) {
        _startTimer();
      }
    }
  }

  // Toggle mute state
  Future<void> toggleMute() async {
    try {
      _isMuted = !_isMuted;
      
      // Update audio player volume if it exists
      if (_audioPlayer != null) {
        await _audioPlayer.setVolume(_isMuted ? 0.0 : 1.0);
      }
      
      // Update background player volume if it exists
      try {
        await _backgroundPlayer.setVolume(_isMuted ? 0.0 : 0.5); // Background music at half volume when not muted
      } catch (e) {
        debugPrint('Error setting background volume: $e');
      }
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error toggling mute: $e');
      // Revert the mute state if there was an error
      _isMuted = !_isMuted;
      rethrow;
    }
  }

  // Initialize background music player
  Future<bool> _initializeBackgroundMusic() async {
    try {
      debugPrint('Initializing background music...');
      
      // Reset the player to ensure clean state
      await _backgroundPlayer.stop();
      
      // Set release mode to loop
      await _backgroundPlayer.setReleaseMode(ReleaseMode.loop);
      
      // On web, we need to handle audio context differently
      if (kIsWeb) {
        debugPrint('Configuring audio for web platform');
        try {
          // For web, we'll use a simpler configuration
          // The main fix for web is to ensure the audio is played in response to a user gesture
          await _backgroundPlayer.setAudioContext(
            const AudioContext(
              // Keep it simple for web compatibility
            ),
          );
          debugPrint('Web audio context configured successfully');
        } catch (e) {
          debugPrint('Error configuring web audio context: $e');
          // Continue even if audio context configuration fails
        }
      }
      
      final volume = _isMuted ? 0.0 : _backgroundMusicVolume;
      await _backgroundPlayer.setVolume(volume);
      debugPrint('Background music volume set to: $volume');
      
      // Try to load background music
      try {
        debugPrint('Loading background music from assets...');
        await _backgroundPlayer.setSource(AssetSource('audio/background_music.mp3'));
        debugPrint('Background music loaded successfully');
        return true;
      } catch (e) {
        debugPrint('Error loading background music: $e');
        
        // Try loading from a different path or with different extensions
        final possiblePaths = [
          'assets/audio/background_music.mp3',
          'audio/background_music.wav',
          'assets/audio/background_music.wav',
        ];
        
        for (final path in possiblePaths) {
          try {
            debugPrint('Trying alternative path: $path');
            await _backgroundPlayer.setSource(AssetSource(path));
            debugPrint('Successfully loaded from alternative path: $path');
            return true;
          } catch (e) {
            debugPrint('Failed to load from $path: $e');
          }
        }
        
        // If all else fails, use silent audio
        debugPrint('All audio source attempts failed, falling back to silent audio...');
        try {
          final tempDir = await getTemporaryDirectory();
          final silentAudioFile = File('${tempDir.path}/silent_audio.mp3');
          
          if (!await silentAudioFile.exists()) {
            debugPrint('Creating silent audio file...');
            await silentAudioFile.create(recursive: true);
            // Create a minimal silent MP3 file (header only)
            await silentAudioFile.writeAsBytes([
              0x49, 0x44, 0x33, 0x03, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
              0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
            ]);
            debugPrint('Silent audio file created at: ${silentAudioFile.path}');
          }
          
          await _backgroundPlayer.setSource(DeviceFileSource(silentAudioFile.path));
          debugPrint('Using silent audio as fallback');
          return true;
        } catch (e) {
          debugPrint('Failed to initialize silent audio: $e');
          return false;
        }
      }
    } catch (e) {
      debugPrint('Unexpected error in _initializeBackgroundMusic: $e');
      return false;
    }
  }

  // Toggle background music
  Future<void> toggleBackgroundMusic() async {
    try {
      if (_isBackgroundMusicPlaying) {
        debugPrint('Pausing background music...');
        await _backgroundPlayer.pause();
        _isBackgroundMusicPlaying = false;
      } else {
        debugPrint('Starting background music...');
        
        // Always reinitialize to ensure we have a valid source
        await _initializeBackgroundMusic();
        
        // For web platform, we need to handle autoplay restrictions
        if (kIsWeb) {
          debugPrint('Running on web platform, handling autoplay restrictions');
          try {
            // On web, we need to play in response to a user gesture
            await _backgroundPlayer.resume();
            _isBackgroundMusicPlaying = true;
          } catch (e) {
            debugPrint('Error playing audio on web: $e');
            debugPrint('This might be due to browser autoplay restrictions. Make sure to call this from a user gesture.');
            _isBackgroundMusicPlaying = false;
          }
        } else {
          // For non-web platforms, use the standard approach
          if (_backgroundPlayer.source != null) {
            await _backgroundPlayer.resume();
            _isBackgroundMusicPlaying = true;
          } else {
            debugPrint('No valid audio source available for background music');
            _isBackgroundMusicPlaying = false;
          }
        }
      }
      debugPrint('Background music is now ${_isBackgroundMusicPlaying ? 'playing' : 'paused'}');
      notifyListeners();
    } catch (e) {
      debugPrint('Error toggling background music: $e');
      _isBackgroundMusicPlaying = false;
      notifyListeners();
      // Don't rethrow to prevent app crashes from background music issues
    }
  }
  
  Future<void> setBackgroundMusicVolume(double volume) async {
    _backgroundMusicVolume = volume.clamp(0.0, 1.0);
    await _backgroundPlayer.setVolume(_backgroundMusicVolume);
    notifyListeners();
  }

  // Clean up resources
  @override
  void dispose() {
    _timer?.cancel();
    _poseTimer?.cancel();
    _audioPlayer.dispose();
    _backgroundPlayer.dispose();
    _poseService.dispose();
    super.dispose();
  }
}
