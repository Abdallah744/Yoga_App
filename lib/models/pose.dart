import 'package:json_annotation/json_annotation.dart';

part 'pose.g.dart';

@JsonSerializable()
class Pose {
  final String id;
  final String name;
  final List<String> description;
  final String imagePath;
  final String audioPath;
  final int duration; // Duration in seconds

  Pose({
    required this.id,
    required this.name,
    required this.description,
    required this.imagePath,
    required this.audioPath,
    required this.duration,
  });

  // Connect the generated [_$PoseFromJson] function to the `fromJson` factory.
  factory Pose.fromJson(Map<String, dynamic> json) => _$PoseFromJson(json);

  // Connect the generated [_$PoseToJson] function to the `toJson` method.
  Map<String, dynamic> toJson() => _$PoseToJson(this);
}
