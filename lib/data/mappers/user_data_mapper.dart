import 'package:xremby/data/dto/user_data_dto.dart';
import 'package:xremby/data/models/emby_item.dart';

/// UserData 映射器
/// 负责 DTO 和 Domain Model 之间的转换
class UserDataMapper {
  /// DTO → Domain Model
  static UserData toDomain(UserDataDto dto) {
    // 解析 lastPlayedDate
    DateTime? lastPlayedDate;
    if (dto.lastPlayedDate != null) {
      lastPlayedDate = DateTime.tryParse(dto.lastPlayedDate!);
    }

    return UserData(
      played: dto.played ?? false,
      isFavorite: dto.isFavorite ?? false,
      playbackPositionTicks: dto.playbackPositionTicks ?? 0.0,
      playedPercentage: dto.playedPercentage ?? 0.0,
      lastPlayedDate: lastPlayedDate,
      unplayedItemCount: dto.unplayedItemCount,
    );
  }

  /// Domain Model → DTO
  static UserDataDto toDto(UserData domain) => UserDataDto(
    played: domain.played,
    isFavorite: domain.isFavorite,
    playbackPositionTicks: domain.playbackPositionTicks,
    playedPercentage: domain.playedPercentage,
    lastPlayedDate: domain.lastPlayedDate?.toIso8601String(),
    unplayedItemCount: domain.unplayedItemCount,
  );
}
