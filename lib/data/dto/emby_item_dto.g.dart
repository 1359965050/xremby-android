// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'emby_item_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EmbyItemDto _$EmbyItemDtoFromJson(Map<String, dynamic> json) => EmbyItemDto(
      id: json['Id'] as String?,
      name: json['Name'] as String?,
      type: json['Type'] as String?,
      serverId: json['ServerId'] as String?,
      seriesId: json['SeriesId'] as String?,
      seriesName: json['SeriesName'] as String?,
      parentId: json['ParentId'] as String?,
      indexNumber: (json['IndexNumber'] as num?)?.toInt(),
      parentIndexNumber: (json['ParentIndexNumber'] as num?)?.toInt(),
      imageTags: json['ImageTags'] as Map<String, dynamic>?,
      backdropImageTags: (json['BackdropImageTags'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      userData: json['UserData'] == null
          ? null
          : UserDataDto.fromJson(json['UserData'] as Map<String, dynamic>),
      runTimeTicks: (json['RunTimeTicks'] as num?)?.toInt(),
      mediaSources: (json['MediaSources'] as List<dynamic>?)
          ?.map((e) => e as Map<String, dynamic>)
          .toList(),
      seriesPrimaryImageTag: json['SeriesPrimaryImageTag'] as String?,
      parentPrimaryImageTag: json['ParentPrimaryImageTag'] as String?,
      parentLogoImageTag: json['ParentLogoImageTag'] as String?,
      parentBackdropImageTags:
          (json['ParentBackdropImageTags'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList(),
      overview: json['Overview'] as String?,
      path: json['Path'] as String?,
      collectionType: json['CollectionType'] as String?,
      chapters: (json['Chapters'] as List<dynamic>?)
          ?.map((e) => ChapterDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      communityRating: (json['CommunityRating'] as num?)?.toDouble(),
      productionYear: (json['ProductionYear'] as num?)?.toInt(),
      people: (json['People'] as List<dynamic>?)
          ?.map((e) => PersonDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      datePlayed: json['DatePlayed'] as String?,
      dateCreated: json['DateCreated'] as String?,
      genres:
          (json['Genres'] as List<dynamic>?)?.map((e) => e as String).toList(),
      officialRating: json['OfficialRating'] as String?,
      childCount: (json['ChildCount'] as num?)?.toInt(),
      recursiveItemCount: (json['RecursiveItemCount'] as num?)?.toInt(),
      providerIds: (json['ProviderIds'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ),
    );

Map<String, dynamic> _$EmbyItemDtoToJson(EmbyItemDto instance) =>
    <String, dynamic>{
      'Id': instance.id,
      'Name': instance.name,
      'Type': instance.type,
      'ServerId': instance.serverId,
      'SeriesId': instance.seriesId,
      'SeriesName': instance.seriesName,
      'ParentId': instance.parentId,
      'IndexNumber': instance.indexNumber,
      'ParentIndexNumber': instance.parentIndexNumber,
      'ImageTags': instance.imageTags,
      'BackdropImageTags': instance.backdropImageTags,
      'UserData': instance.userData?.toJson(),
      'RunTimeTicks': instance.runTimeTicks,
      'MediaSources': instance.mediaSources,
      'SeriesPrimaryImageTag': instance.seriesPrimaryImageTag,
      'ParentPrimaryImageTag': instance.parentPrimaryImageTag,
      'ParentLogoImageTag': instance.parentLogoImageTag,
      'ParentBackdropImageTags': instance.parentBackdropImageTags,
      'Overview': instance.overview,
      'Path': instance.path,
      'CollectionType': instance.collectionType,
      'Chapters': instance.chapters?.map((e) => e.toJson()).toList(),
      'CommunityRating': instance.communityRating,
      'ProductionYear': instance.productionYear,
      'People': instance.people?.map((e) => e.toJson()).toList(),
      'DatePlayed': instance.datePlayed,
      'DateCreated': instance.dateCreated,
      'Genres': instance.genres,
      'OfficialRating': instance.officialRating,
      'ChildCount': instance.childCount,
      'RecursiveItemCount': instance.recursiveItemCount,
      'ProviderIds': instance.providerIds,
    };
