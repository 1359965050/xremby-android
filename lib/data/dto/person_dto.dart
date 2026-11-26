import 'package:json_annotation/json_annotation.dart';

part 'person_dto.g.dart';

/// 演职人员 DTO
/// 对应 Emby API 的 Person 结构
@JsonSerializable()
class PersonDto {

  const PersonDto({
    this.id,
    this.name,
    this.role,
    this.type,
    this.primaryImageTag,
  });

  factory PersonDto.fromJson(Map<String, dynamic> json) =>
      _$PersonDtoFromJson(json);
  @JsonKey(name: 'Id')
  final String? id;

  @JsonKey(name: 'Name')
  final String? name;

  @JsonKey(name: 'Role')
  final String? role;

  @JsonKey(name: 'Type')
  final String? type;

  @JsonKey(name: 'PrimaryImageTag')
  final String? primaryImageTag;

  Map<String, dynamic> toJson() => _$PersonDtoToJson(this);
}
