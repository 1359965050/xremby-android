// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chapter_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChapterDto _$ChapterDtoFromJson(Map<String, dynamic> json) => ChapterDto(
      name: json['Name'] as String?,
      startPositionTicks: (json['StartPositionTicks'] as num?)?.toInt(),
      imageTag: json['ImageTag'] as String?,
    );

Map<String, dynamic> _$ChapterDtoToJson(ChapterDto instance) =>
    <String, dynamic>{
      'Name': instance.name,
      'StartPositionTicks': instance.startPositionTicks,
      'ImageTag': instance.imageTag,
    };
