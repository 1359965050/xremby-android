// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_data_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UserDataDto _$UserDataDtoFromJson(Map<String, dynamic> json) => UserDataDto(
      played: json['Played'] as bool?,
      playbackPositionTicks:
          (json['PlaybackPositionTicks'] as num?)?.toDouble(),
      playedPercentage: (json['PlayedPercentage'] as num?)?.toDouble(),
      lastPlayedDate: json['LastPlayedDate'] as String?,
      isFavorite: json['IsFavorite'] as bool?,
      playCount: (json['PlayCount'] as num?)?.toInt(),
      unplayedItemCount: (json['UnplayedItemCount'] as num?)?.toInt(),
    );

Map<String, dynamic> _$UserDataDtoToJson(UserDataDto instance) =>
    <String, dynamic>{
      'Played': instance.played,
      'PlaybackPositionTicks': instance.playbackPositionTicks,
      'PlayedPercentage': instance.playedPercentage,
      'LastPlayedDate': instance.lastPlayedDate,
      'IsFavorite': instance.isFavorite,
      'PlayCount': instance.playCount,
      'UnplayedItemCount': instance.unplayedItemCount,
    };
