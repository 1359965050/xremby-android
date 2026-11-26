import 'package:xremby/data/dto/emby_item_dto.dart';
import 'package:xremby/data/mappers/chapter_mapper.dart';
import 'package:xremby/data/mappers/person_mapper.dart';
import 'package:xremby/data/mappers/user_data_mapper.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/models/media_source.dart';

/// EmbyItem 映射器
/// 负责 DTO 和 Domain Model 之间的转换
class EmbyItemMapper {
  /// DTO → Domain Model
  static EmbyItem toDomain(EmbyItemDto dto) {
    // 处理 UserData，优先使用 lastPlayedDate，fallback 到 datePlayed
    UserData? userData;
    if (dto.userData != null) {
      userData = UserDataMapper.toDomain(dto.userData!);

      // 如果 userData 没有 lastPlayedDate，但 dto 有 datePlayed，则使用 datePlayed
      if (userData.lastPlayedDate == null && dto.datePlayed != null) {
        final datePlayed = DateTime.tryParse(dto.datePlayed!);
        if (datePlayed != null) {
          userData = userData.copyWith(lastPlayedDate: datePlayed);
        }
      }
    }

    return EmbyItem(
      id: dto.id ?? '',
      name: dto.name ?? 'Unknown',
      type: dto.type ?? 'Unknown',
      serverId: dto.serverId,
      seriesId: dto.seriesId,
      seriesName: dto.seriesName,
      parentId: dto.parentId,
      indexNumber: dto.indexNumber,
      parentIndexNumber: dto.parentIndexNumber,
      imageTags: dto.imageTags,
      backdropImageTags: dto.backdropImageTags?.cast<dynamic>(),
      userData: userData,
      runTimeTicks: dto.runTimeTicks,
      mediaSources: dto.mediaSources?.map(MediaSource.fromJson).toList(),
      seriesPrimaryImageTag: dto.seriesPrimaryImageTag,
      parentPrimaryImageTag: dto.parentPrimaryImageTag,
      parentLogoImageTag: dto.parentLogoImageTag,
      parentBackdropImageTags: dto.parentBackdropImageTags?.cast<dynamic>(),
      overview: dto.overview,
      path: dto.path,
      collectionType: dto.collectionType,
      chapters: ChapterMapper.toDomainList(dto.chapters),
      communityRating: dto.communityRating,
      productionYear: dto.productionYear,
      people: PersonMapper.toDomainList(dto.people),
      genres: dto.genres,
      officialRating: dto.officialRating,
      dateCreated: dto.dateCreated != null
          ? DateTime.tryParse(dto.dateCreated!)
          : null,
      childCount: dto.childCount,
      recursiveItemCount: dto.recursiveItemCount,
      providerIds: dto.providerIds,
    );
  }

  /// Domain Model → DTO
  static EmbyItemDto toDto(EmbyItem domain) => EmbyItemDto(
    id: domain.id,
    name: domain.name,
    type: domain.type,
    serverId: domain.serverId,
    seriesId: domain.seriesId,
    seriesName: domain.seriesName,
    parentId: domain.parentId,
    indexNumber: domain.indexNumber,
    parentIndexNumber: domain.parentIndexNumber,
    imageTags: domain.imageTags,
    backdropImageTags: domain.backdropImageTags?.cast<String>(),
    userData: domain.userData != null
        ? UserDataMapper.toDto(domain.userData!)
        : null,
    runTimeTicks: domain.runTimeTicks,
    mediaSources: domain.mediaSources?.map((e) => e.toJson()).toList(),
    seriesPrimaryImageTag: domain.seriesPrimaryImageTag,
    parentPrimaryImageTag: domain.parentPrimaryImageTag,
    parentBackdropImageTags: domain.parentBackdropImageTags?.cast<String>(),
    overview: domain.overview,
    path: domain.path,
    collectionType: domain.collectionType,
    chapters: domain.chapters?.map(ChapterMapper.toDto).toList(),
    communityRating: domain.communityRating,
    productionYear: domain.productionYear,
    people: domain.people?.map(PersonMapper.toDto).toList(),
    genres: domain.genres,
    officialRating: domain.officialRating,
    childCount: domain.childCount,
    recursiveItemCount: domain.recursiveItemCount,
    providerIds: domain.providerIds,
  );

  /// 批量转换 DTO → Domain
  static List<EmbyItem> toDomainList(List<EmbyItemDto> dtoList) =>
      dtoList.map(toDomain).toList();

  /// 批量转换 Domain → DTO
  static List<EmbyItemDto> toDtoList(List<EmbyItem> domainList) =>
      domainList.map(toDto).toList();
}
