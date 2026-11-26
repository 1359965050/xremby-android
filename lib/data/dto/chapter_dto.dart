import 'package:json_annotation/json_annotation.dart';

part 'chapter_dto.g.dart';

/// 章节 DTO
/// 对应 Emby API 的 Chapter 结构
@JsonSerializable()
class ChapterDto {

  const ChapterDto({this.name, this.startPositionTicks, this.imageTag});

  factory ChapterDto.fromJson(Map<String, dynamic> json) =>
      _$ChapterDtoFromJson(json);
  @JsonKey(name: 'Name')
  final String? name;

  @JsonKey(name: 'StartPositionTicks')
  final int? startPositionTicks;

  @JsonKey(name: 'ImageTag')
  final String? imageTag;

  Map<String, dynamic> toJson() => _$ChapterDtoToJson(this);
}
