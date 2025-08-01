// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pose.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Pose _$PoseFromJson(Map<String, dynamic> json) => Pose(
  id: json['id'] as String,
  name: json['name'] as String,
  description: (json['description'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  imagePath: json['imagePath'] as String,
  audioPath: json['audioPath'] as String,
  duration: (json['duration'] as num).toInt(),
);

Map<String, dynamic> _$PoseToJson(Pose instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'description': instance.description,
  'imagePath': instance.imagePath,
  'audioPath': instance.audioPath,
  'duration': instance.duration,
};
