import 'package:xremby/data/dto/chapter_dto.dart';
import 'package:xremby/data/models/emby_item.dart';

/// Chapter 映射器
/// 负责 DTO 和 Domain Model 之间的转换
class ChapterMapper {
  /// DTO → Domain Model
  static Chapter toDomain(ChapterDto dto) => Chapter(
      name: dto.name ?? '',
      startPositionTicks: dto.startPositionTicks ?? 0,
    );

  /// Domain Model → DTO
  static ChapterDto toDto(Chapter domain) => ChapterDto(
      name: domain.name,
      startPositionTicks: domain.startPositionTicks,
    );

  /// 批量转换 DTO → Domain
  static List<Chapter>? toDomainList(List<ChapterDto>? dtoList) => dtoList?.map(toDomain).toList();
}
