import 'package:json_annotation/json_annotation.dart';
import 'package:xremby/data/dto/chapter_dto.dart';
import 'package:xremby/data/dto/person_dto.dart';
import 'package:xremby/data/dto/user_data_dto.dart';

part 'emby_item_dto.g.dart';

/// Emby 项目 DTO
/// 对应 Emby API 的 Item 结构
@JsonSerializable(explicitToJson: true)
class EmbyItemDto {
  const EmbyItemDto({
    this.id,
    this.name,
    this.type,
    this.serverId,
    this.seriesId,
    this.seriesName,
    this.parentId,
    this.indexNumber,
    this.parentIndexNumber,
    this.imageTags,
    this.backdropImageTags,
    this.userData,
    this.runTimeTicks,
    this.mediaSources,
    this.seriesPrimaryImageTag,
    this.parentPrimaryImageTag,
    this.parentLogoImageTag,
    this.parentBackdropImageTags,
    this.overview,
    this.path,
    this.collectionType,
    this.chapters,
    this.communityRating,
    this.productionYear,
    this.people,
    this.datePlayed,
    this.dateCreated,
    this.genres,
    this.officialRating,
    this.childCount,
    this.recursiveItemCount,
    this.providerIds,
  });

  factory EmbyItemDto.fromJson(Map<String, dynamic> json) =>
      _$EmbyItemDtoFromJson(json);
  @JsonKey(name: 'Id')
  final String? id;

  @JsonKey(name: 'Name')
  final String? name;

  @JsonKey(name: 'Type')
  final String? type;

  @JsonKey(name: 'ServerId')
  final String? serverId;

  @JsonKey(name: 'SeriesId')
  final String? seriesId;

  @JsonKey(name: 'SeriesName')
  final String? seriesName;

  @JsonKey(name: 'ParentId')
  final String? parentId;

  @JsonKey(name: 'IndexNumber')
  final int? indexNumber;

  @JsonKey(name: 'ParentIndexNumber')
  final int? parentIndexNumber;

  @JsonKey(name: 'ImageTags')
  final Map<String, dynamic>? imageTags;

  @JsonKey(name: 'BackdropImageTags')
  final List<String>? backdropImageTags;

  @JsonKey(name: 'UserData')
  final UserDataDto? userData;

  @JsonKey(name: 'RunTimeTicks')
  final int? runTimeTicks;

  @JsonKey(name: 'MediaSources')
  final List<Map<String, dynamic>>? mediaSources;

  @JsonKey(name: 'SeriesPrimaryImageTag')
  final String? seriesPrimaryImageTag;

  @JsonKey(name: 'ParentPrimaryImageTag')
  final String? parentPrimaryImageTag;

  @JsonKey(name: 'ParentLogoImageTag')
  final String? parentLogoImageTag;

  @JsonKey(name: 'ParentBackdropImageTags')
  final List<String>? parentBackdropImageTags;

  @JsonKey(name: 'Overview')
  final String? overview;

  @JsonKey(name: 'Path')
  final String? path;

  @JsonKey(name: 'CollectionType')
  final String? collectionType;

  @JsonKey(name: 'Chapters')
  final List<ChapterDto>? chapters;

  @JsonKey(name: 'CommunityRating')
  final double? communityRating;

  @JsonKey(name: 'ProductionYear')
  final int? productionYear;

  @JsonKey(name: 'People')
  final List<PersonDto>? people;

  @JsonKey(name: 'DatePlayed')
  final String? datePlayed;

  @JsonKey(name: 'DateCreated')
  final String? dateCreated;

  @JsonKey(name: 'Genres')
  final List<String>? genres;

  @JsonKey(name: 'OfficialRating')
  final String? officialRating;

  @JsonKey(name: 'ChildCount')
  final int? childCount;

  @JsonKey(name: 'RecursiveItemCount')
  final int? recursiveItemCount;

  @JsonKey(name: 'ProviderIds')
  final Map<String, String>? providerIds;

  Map<String, dynamic> toJson() => _$EmbyItemDtoToJson(this);
}
