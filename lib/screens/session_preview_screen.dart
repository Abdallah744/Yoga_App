import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/yoga_session_provider.dart';
import '../models/pose.dart';
import 'home_screen.dart';

class SessionPreviewScreen extends StatelessWidget {
  const SessionPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Session Preview'),
      ),
      body: Consumer<YogaSessionProvider>(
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

          if (session.poses.isEmpty) {
            return const Center(
              child: Text('No poses available for this session.'),
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  '${session.poses.length} Poses • ${_calculateTotalDuration(session.poses)} min',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: session.poses.length,
                  itemBuilder: (context, index) {
                    final pose = session.poses[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: ListTile(
                        leading: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.image, size: 30, color: Colors.grey),
                        ),
                        title: Text(pose.name),
                        subtitle: Text('${pose.duration} seconds'),
                        trailing: Text(
                          '${index + 1}/${session.poses.length}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    // Navigate to the session screen
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const HomeScreen(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Start Session',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _calculateTotalDuration(List<Pose> poses) {
    final totalSeconds = poses.fold<int>(
      0,
      (int sum, pose) => sum + (pose.duration),
    );
    final minutes = (totalSeconds ~/ 60);
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
