// ignore_for_file: use_build_context_synchronously, deprecated_member_use, dead_code

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/yoga_session_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showVolumeSlider = false;

  // Helper method to load images with error handling
  Future<ImageInfo> _loadImage(String imagePath, BuildContext context) async {
    final completer = Completer<ImageInfo>();
    
    try {
      // First try to load the image as an asset
      final ByteData data = await rootBundle.load(imagePath);
      final bytes = data.buffer.asUint8List();
      
      // Decode the image
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      
      if (!completer.isCompleted) {
        final imageInfo = ImageInfo(
          image: frame.image,
          scale: 1.0,
          debugLabel: imagePath,
        );
        completer.complete(imageInfo);
      }
    } catch (e) {
      debugPrint('Error loading image: $e');
      if (!completer.isCompleted) {
        completer.completeError(e);
      }
    }
    
    return completer.future;
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yoga Session'),
        actions: [
          // Mute/Unmute button
          Consumer<YogaSessionProvider>(
            builder: (context, session, _) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Mute/Unmute button
                  StatefulBuilder(
                    builder: (context, setState) {
                      bool isMuting = false;
                      
                      return IconButton(
                        icon: isMuting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.grey),
                                ),
                              )
                            : Icon(
                                session.isMuted 
                                    ? Icons.volume_off 
                                    : Icons.volume_up,
                                color: session.isMuted 
                                    ? Colors.red 
                                    : Theme.of(context).colorScheme.primary,
                              ),
                        onPressed: () async {
                          if (isMuting) return;
                          
                          setState(() => isMuting = true);
                          try {
                            await session.toggleMute();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    session.isMuted 
                                        ? 'Sound muted' 
                                        : 'Sound unmuted',
                                  ),
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Failed to toggle mute'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          } finally {
                            if (mounted) {
                              setState(() => isMuting = false);
                            }
                          }
                        },
                        tooltip: session.isMuted ? 'Unmute' : 'Mute',
                      );
                    },
                  ),
                  // Background music toggle
                  IconButton(
                    icon: Icon(
                      session.isBackgroundMusicPlaying
                          ? Icons.music_note
                          : Icons.music_off,
                      color: session.isBackgroundMusicPlaying
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                    onPressed: () async {
                      await session.toggleBackgroundMusic();
                      setState(() {
                        _showVolumeSlider = session.isBackgroundMusicPlaying;
                      });
                      if (session.isBackgroundMusicPlaying) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Background music on'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      }
                    },
                    tooltip: session.isBackgroundMusicPlaying
                        ? 'Background music: ON'
                        : 'Background music: OFF',
                  ),
                ],
              );
            },
          ),
          // Info button
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              // Show session info or instructions
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Yoga Session'),
                  content: const Text(
                    'Follow along with the guided yoga session. The app will automatically advance to the next pose when the timer runs out.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Volume slider that appears when music is playing
          Consumer<YogaSessionProvider>(
            builder: (context, session, _) {
              if (!_showVolumeSlider) return const SizedBox.shrink();
              
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                color: Colors.grey[100],
                child: Row(
                  children: [
                    const Icon(Icons.volume_down, size: 20),
                    Expanded(
                      child: Slider(
                        value: session.backgroundMusicVolume,
                        onChanged: (value) {
                          session.setBackgroundMusicVolume(value);
                        },
                        min: 0.0,
                        max: 1.0,
                        divisions: 10,
                        label: '${(session.backgroundMusicVolume * 100).round()}%',
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () {
                        setState(() {
                          _showVolumeSlider = false;
                        });
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              );
            },
          ),
          // Main content
          Expanded(
            child: Consumer<YogaSessionProvider>(
              builder: (context, session, _) {
          if (session.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (session.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 60),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading session',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    session.error!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.red,
                        ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => session.initialize(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (session.currentPose == null) {
            return const Center(
              child: Text('No poses available'),
            );
          }

          return _buildSessionView(context, session);
              },
            ),
          ),
        ],
      ),
    );
  }

  
  Widget _buildSessionView(BuildContext context, YogaSessionProvider session) {
    return Column(
      children: [
        // Progress indicator
        LinearProgressIndicator(
          value: session.progress,
          backgroundColor: Colors.grey[200],
          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50)),
          minHeight: 8,
        ),
        
        // Current pose information
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Pose counter
                Text(
                  'Pose ${session.currentPoseNumber} of ${session.totalPoses}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                
                // Pose name
                Text(
                  session.currentPose!.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                
                // Pose image with responsive sizing and error handling
                LayoutBuilder(
                  builder: (context, constraints) {
                    final imageHeight = constraints.maxWidth * 0.8; // 80% of container width
                    return Container(
                      height: imageHeight,
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(horizontal: 16.0),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: FutureBuilder<ImageInfo>(
                          future: _loadImage(session.currentPose!.imagePath, context),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            } else if (snapshot.hasError) {
                              debugPrint('Error loading image: ${snapshot.error}');
                              return Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    size: 50,
                                    color: Colors.red,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Could not load image\n${session.currentPose!.name}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Colors.red, fontSize: 12),
                                  ),
                                ],
                              );
                            } else if (snapshot.hasData) {
                              return RawImage(
                                image: snapshot.data!.image,
                                fit: BoxFit.contain,
                                width: double.infinity,
                                height: imageHeight,
                              );
                            } else {
                              return const Center(child: Text('No image available'));
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                
                // Pose description
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: session.currentPose!.description.map((desc) => 
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Text(
                        desc,
                        style: Theme.of(context).textTheme.bodyLarge,
                        textAlign: TextAlign.left,
                      ),
                    )
                  ).toList(),
                ),
                const SizedBox(height: 32),
                
                // Timer
                Text(
                  '${(session.remainingSeconds ~/ 60).toString().padLeft(2, '0')}:${(session.remainingSeconds % 60).toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
        
        // Controls
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Previous button
              IconButton(
                icon: const Icon(Icons.skip_previous, size: 36),
                onPressed: session.currentPoseNumber > 1 ? () {
                  session.previousPose();
                } : null,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.grey[200],
                  padding: const EdgeInsets.all(12),
                ),
              ),
              
              // Play/Pause button
              FloatingActionButton(
                onPressed: session.togglePlayPause,
                child: Icon(
                  session.isPlaying ? Icons.pause : Icons.play_arrow,
                  size: 32,
                ),
              ),
              
              // Next button
              IconButton(
                icon: const Icon(Icons.skip_next, size: 36),
                onPressed: session.currentPoseNumber < session.totalPoses ? () {
                  session.nextPose();
                } : null,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.grey[200],
                  padding: const EdgeInsets.all(12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
