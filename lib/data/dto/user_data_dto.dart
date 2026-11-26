import 'package:json_annotation/json_annotation.dart';

part 'user_data_dto.g.dart';

/// 用户数据 DTO
/// 对应 Emby API 的 UserData 结构
@JsonSerializable()
class UserDataDto {
  const UserDataDto({
    this.played,
    this.playbackPositionTicks,
    this.playedPercentage,
    this.lastPlayedDate,
    this.isFavorite,
    this.playCount,
    this.unplayedItemCount,
  });

  factory UserDataDto.fromJson(Map<String, dynamic> json) =>
      _$UserDataDtoFromJson(json);
  @JsonKey(name: 'Played')
  final bool? played;

  @JsonKey(name: 'PlaybackPositionTicks')
  final double? playbackPositionTicks;

  @JsonKey(name: 'PlayedPercentage')
  final double? playedPercentage;

  @JsonKey(name: 'LastPlayedDate')
  final String? lastPlayedDate;

  @JsonKey(name: 'IsFavorite')
  final bool? isFavorite;

  @JsonKey(name: 'PlayCount')
  final int? playCount;

  @JsonKey(name: 'UnplayedItemCount')
  final int? unplayedItemCount;

  Map<String, dynamic> toJson() => _$UserDataDtoToJson(this);
}
