// ignore_for_file: depend_on_referenced_packages, avoid_print

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import '../models/pose.dart';

class PoseService {
  static const String _posesAssetPath = 'assets/poses.json';
  String? _lastKnownJson;
  
  // Stream controller for pose updates
  final _posesStreamController = StreamController<List<Pose>>.broadcast();
  
  // Public stream that emits whenever poses are updated
  Stream<List<Pose>> get posesStream => _posesStreamController.stream;
  
  // Load poses from the JSON file
  Future<List<Pose>> loadPoses() async {
    try {
      // Load the JSON file from assets
      final String response = await rootBundle.loadString(_posesAssetPath);
      
      // Check if the content has changed
      if (response == _lastKnownJson) {
        // No changes, return empty to indicate no update
        return [];
      }
      
      // Update last known content
      _lastKnownJson = response;
      
      // Parse the JSON string into a list of dynamic maps
      final List<dynamic> data = json.decode(response);
      
      // Convert each map in the list to a Pose object
      final poses = data.map((json) => Pose.fromJson(json)).toList();
      
      // Notify listeners about the update
      _posesStreamController.add(poses);
      
      // Start watching for file changes if not already watching
      _watchForChanges();
      
      return poses;
    } catch (e) {
      // Handle any errors (e.g., file not found, invalid JSON)
      print('Error loading poses: $e');
      // Return an empty list to indicate failure
      return [];
    }
  }
  
  // Watch for changes in the assets directory
  void _watchForChanges() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      // File watching is more reliable on desktop/web
      try {
        final appDocDir = await getApplicationDocumentsDirectory();
        final file = File(path.join(appDocDir.path, 'assets/poses.json'));
        
        // If the file doesn't exist in the documents directory, copy it from assets
        if (!await file.exists()) {
          await file.create(recursive: true);
          final assetData = await rootBundle.load(_posesAssetPath);
          await file.writeAsBytes(assetData.buffer.asUint8List());
        }
        
        // Watch the file for changes (simplified for cross-platform)
        file.watch().listen((event) async {
          // Check if the file was modified (simplified check)
          if (event.type == FileSystemEvent.modify) {
            try {
              final content = await file.readAsString();
              if (content != _lastKnownJson) {
                _lastKnownJson = content;
                final data = json.decode(content) as List<dynamic>;
                final poses = data.map((json) => Pose.fromJson(json)).toList();
                _posesStreamController.add(poses);
              }
            } catch (e) {
              print('Error reading updated poses file: $e');
            }
          }
        });
      } catch (e) {
        print('Error setting up file watcher: $e');
      }
    }
  }
  
  // Dispose the stream controller when done
  void dispose() {
    _posesStreamController.close();
  }
}
