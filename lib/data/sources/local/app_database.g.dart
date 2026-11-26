// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ApiCachesTable extends ApiCaches
    with TableInfo<$ApiCachesTable, ApiCacheData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ApiCachesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cacheKeyMeta =
      const VerificationMeta('cacheKey');
  @override
  late final GeneratedColumn<String> cacheKey = GeneratedColumn<String>(
      'cache_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _dataJsonMeta =
      const VerificationMeta('dataJson');
  @override
  late final GeneratedColumn<String> dataJson = GeneratedColumn<String>(
      'data_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _etagMeta = const VerificationMeta('etag');
  @override
  late final GeneratedColumn<String> etag = GeneratedColumn<String>(
      'etag', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _timestampMeta =
      const VerificationMeta('timestamp');
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
      'timestamp', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [cacheKey, dataJson, etag, timestamp];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'api_caches';
  @override
  VerificationContext validateIntegrity(Insertable<ApiCacheData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('cache_key')) {
      context.handle(_cacheKeyMeta,
          cacheKey.isAcceptableOrUnknown(data['cache_key']!, _cacheKeyMeta));
    } else if (isInserting) {
      context.missing(_cacheKeyMeta);
    }
    if (data.containsKey('data_json')) {
      context.handle(_dataJsonMeta,
          dataJson.isAcceptableOrUnknown(data['data_json']!, _dataJsonMeta));
    } else if (isInserting) {
      context.missing(_dataJsonMeta);
    }
    if (data.containsKey('etag')) {
      context.handle(
          _etagMeta, etag.isAcceptableOrUnknown(data['etag']!, _etagMeta));
    }
    if (data.containsKey('timestamp')) {
      context.handle(_timestampMeta,
          timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta));
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cacheKey};
  @override
  ApiCacheData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ApiCacheData(
      cacheKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cache_key'])!,
      dataJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}data_json'])!,
      etag: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}etag']),
      timestamp: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}timestamp'])!,
    );
  }

  @override
  $ApiCachesTable createAlias(String alias) {
    return $ApiCachesTable(attachedDatabase, alias);
  }
}

class ApiCacheData extends DataClass implements Insertable<ApiCacheData> {
  final String cacheKey;
  final String dataJson;
  final String? etag;
  final DateTime timestamp;
  const ApiCacheData(
      {required this.cacheKey,
      required this.dataJson,
      this.etag,
      required this.timestamp});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['cache_key'] = Variable<String>(cacheKey);
    map['data_json'] = Variable<String>(dataJson);
    if (!nullToAbsent || etag != null) {
      map['etag'] = Variable<String>(etag);
    }
    map['timestamp'] = Variable<DateTime>(timestamp);
    return map;
  }

  ApiCachesCompanion toCompanion(bool nullToAbsent) {
    return ApiCachesCompanion(
      cacheKey: Value(cacheKey),
      dataJson: Value(dataJson),
      etag: etag == null && nullToAbsent ? const Value.absent() : Value(etag),
      timestamp: Value(timestamp),
    );
  }

  factory ApiCacheData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ApiCacheData(
      cacheKey: serializer.fromJson<String>(json['cacheKey']),
      dataJson: serializer.fromJson<String>(json['dataJson']),
      etag: serializer.fromJson<String?>(json['etag']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cacheKey': serializer.toJson<String>(cacheKey),
      'dataJson': serializer.toJson<String>(dataJson),
      'etag': serializer.toJson<String?>(etag),
      'timestamp': serializer.toJson<DateTime>(timestamp),
    };
  }

  ApiCacheData copyWith(
          {String? cacheKey,
          String? dataJson,
          Value<String?> etag = const Value.absent(),
          DateTime? timestamp}) =>
      ApiCacheData(
        cacheKey: cacheKey ?? this.cacheKey,
        dataJson: dataJson ?? this.dataJson,
        etag: etag.present ? etag.value : this.etag,
        timestamp: timestamp ?? this.timestamp,
      );
  ApiCacheData copyWithCompanion(ApiCachesCompanion data) {
    return ApiCacheData(
      cacheKey: data.cacheKey.present ? data.cacheKey.value : this.cacheKey,
      dataJson: data.dataJson.present ? data.dataJson.value : this.dataJson,
      etag: data.etag.present ? data.etag.value : this.etag,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ApiCacheData(')
          ..write('cacheKey: $cacheKey, ')
          ..write('dataJson: $dataJson, ')
          ..write('etag: $etag, ')
          ..write('timestamp: $timestamp')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(cacheKey, dataJson, etag, timestamp);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ApiCacheData &&
          other.cacheKey == this.cacheKey &&
          other.dataJson == this.dataJson &&
          other.etag == this.etag &&
          other.timestamp == this.timestamp);
}

class ApiCachesCompanion extends UpdateCompanion<ApiCacheData> {
  final Value<String> cacheKey;
  final Value<String> dataJson;
  final Value<String?> etag;
  final Value<DateTime> timestamp;
  final Value<int> rowid;
  const ApiCachesCompanion({
    this.cacheKey = const Value.absent(),
    this.dataJson = const Value.absent(),
    this.etag = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ApiCachesCompanion.insert({
    required String cacheKey,
    required String dataJson,
    this.etag = const Value.absent(),
    required DateTime timestamp,
    this.rowid = const Value.absent(),
  })  : cacheKey = Value(cacheKey),
        dataJson = Value(dataJson),
        timestamp = Value(timestamp);
  static Insertable<ApiCacheData> custom({
    Expression<String>? cacheKey,
    Expression<String>? dataJson,
    Expression<String>? etag,
    Expression<DateTime>? timestamp,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cacheKey != null) 'cache_key': cacheKey,
      if (dataJson != null) 'data_json': dataJson,
      if (etag != null) 'etag': etag,
      if (timestamp != null) 'timestamp': timestamp,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ApiCachesCompanion copyWith(
      {Value<String>? cacheKey,
      Value<String>? dataJson,
      Value<String?>? etag,
      Value<DateTime>? timestamp,
      Value<int>? rowid}) {
    return ApiCachesCompanion(
      cacheKey: cacheKey ?? this.cacheKey,
      dataJson: dataJson ?? this.dataJson,
      etag: etag ?? this.etag,
      timestamp: timestamp ?? this.timestamp,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cacheKey.present) {
      map['cache_key'] = Variable<String>(cacheKey.value);
    }
    if (dataJson.present) {
      map['data_json'] = Variable<String>(dataJson.value);
    }
    if (etag.present) {
      map['etag'] = Variable<String>(etag.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ApiCachesCompanion(')
          ..write('cacheKey: $cacheKey, ')
          ..write('dataJson: $dataJson, ')
          ..write('etag: $etag, ')
          ..write('timestamp: $timestamp, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlaybackHistoriesTable extends PlaybackHistories
    with TableInfo<$PlaybackHistoriesTable, PlaybackHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaybackHistoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
      'item_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _primaryImageTagMeta =
      const VerificationMeta('primaryImageTag');
  @override
  late final GeneratedColumn<String> primaryImageTag = GeneratedColumn<String>(
      'primary_image_tag', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _backdropImageTagMeta =
      const VerificationMeta('backdropImageTag');
  @override
  late final GeneratedColumn<String> backdropImageTag = GeneratedColumn<String>(
      'backdrop_image_tag', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _seriesNameMeta =
      const VerificationMeta('seriesName');
  @override
  late final GeneratedColumn<String> seriesName = GeneratedColumn<String>(
      'series_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _seriesIdMeta =
      const VerificationMeta('seriesId');
  @override
  late final GeneratedColumn<String> seriesId = GeneratedColumn<String>(
      'series_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _seasonNumberMeta =
      const VerificationMeta('seasonNumber');
  @override
  late final GeneratedColumn<int> seasonNumber = GeneratedColumn<int>(
      'season_number', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _episodeNumberMeta =
      const VerificationMeta('episodeNumber');
  @override
  late final GeneratedColumn<int> episodeNumber = GeneratedColumn<int>(
      'episode_number', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _positionMsMeta =
      const VerificationMeta('positionMs');
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
      'position_ms', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _lastPlayedMeta =
      const VerificationMeta('lastPlayed');
  @override
  late final GeneratedColumn<DateTime> lastPlayed = GeneratedColumn<DateTime>(
      'last_played', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _isFinishedMeta =
      const VerificationMeta('isFinished');
  @override
  late final GeneratedColumn<bool> isFinished = GeneratedColumn<bool>(
      'is_finished', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_finished" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isSyncedMeta =
      const VerificationMeta('isSynced');
  @override
  late final GeneratedColumn<bool> isSynced = GeneratedColumn<bool>(
      'is_synced', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_synced" IN (0, 1))'),
      defaultValue: const Constant(true));
  @override
  List<GeneratedColumn> get $columns => [
        itemId,
        name,
        type,
        primaryImageTag,
        backdropImageTag,
        seriesName,
        seriesId,
        seasonNumber,
        episodeNumber,
        positionMs,
        lastPlayed,
        isFinished,
        isSynced
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playback_histories';
  @override
  VerificationContext validateIntegrity(
      Insertable<PlaybackHistoryData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta,
          itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    }
    if (data.containsKey('primary_image_tag')) {
      context.handle(
          _primaryImageTagMeta,
          primaryImageTag.isAcceptableOrUnknown(
              data['primary_image_tag']!, _primaryImageTagMeta));
    }
    if (data.containsKey('backdrop_image_tag')) {
      context.handle(
          _backdropImageTagMeta,
          backdropImageTag.isAcceptableOrUnknown(
              data['backdrop_image_tag']!, _backdropImageTagMeta));
    }
    if (data.containsKey('series_name')) {
      context.handle(
          _seriesNameMeta,
          seriesName.isAcceptableOrUnknown(
              data['series_name']!, _seriesNameMeta));
    }
    if (data.containsKey('series_id')) {
      context.handle(_seriesIdMeta,
          seriesId.isAcceptableOrUnknown(data['series_id']!, _seriesIdMeta));
    }
    if (data.containsKey('season_number')) {
      context.handle(
          _seasonNumberMeta,
          seasonNumber.isAcceptableOrUnknown(
              data['season_number']!, _seasonNumberMeta));
    }
    if (data.containsKey('episode_number')) {
      context.handle(
          _episodeNumberMeta,
          episodeNumber.isAcceptableOrUnknown(
              data['episode_number']!, _episodeNumberMeta));
    }
    if (data.containsKey('position_ms')) {
      context.handle(
          _positionMsMeta,
          positionMs.isAcceptableOrUnknown(
              data['position_ms']!, _positionMsMeta));
    }
    if (data.containsKey('last_played')) {
      context.handle(
          _lastPlayedMeta,
          lastPlayed.isAcceptableOrUnknown(
              data['last_played']!, _lastPlayedMeta));
    } else if (isInserting) {
      context.missing(_lastPlayedMeta);
    }
    if (data.containsKey('is_finished')) {
      context.handle(
          _isFinishedMeta,
          isFinished.isAcceptableOrUnknown(
              data['is_finished']!, _isFinishedMeta));
    }
    if (data.containsKey('is_synced')) {
      context.handle(_isSyncedMeta,
          isSynced.isAcceptableOrUnknown(data['is_synced']!, _isSyncedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId};
  @override
  PlaybackHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaybackHistoryData(
      itemId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}item_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name']),
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type']),
      primaryImageTag: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}primary_image_tag']),
      backdropImageTag: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}backdrop_image_tag']),
      seriesName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}series_name']),
      seriesId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}series_id']),
      seasonNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}season_number']),
      episodeNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}episode_number']),
      positionMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position_ms'])!,
      lastPlayed: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}last_played'])!,
      isFinished: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_finished'])!,
      isSynced: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_synced'])!,
    );
  }

  @override
  $PlaybackHistoriesTable createAlias(String alias) {
    return $PlaybackHistoriesTable(attachedDatabase, alias);
  }
}

class PlaybackHistoryData extends DataClass
    implements Insertable<PlaybackHistoryData> {
  final String itemId;
  final String? name;
  final String? type;
  final String? primaryImageTag;
  final String? backdropImageTag;
  final String? seriesName;
  final String? seriesId;
  final int? seasonNumber;
  final int? episodeNumber;
  final int positionMs;
  final DateTime lastPlayed;
  final bool isFinished;
  final bool isSynced;
  const PlaybackHistoryData(
      {required this.itemId,
      this.name,
      this.type,
      this.primaryImageTag,
      this.backdropImageTag,
      this.seriesName,
      this.seriesId,
      this.seasonNumber,
      this.episodeNumber,
      required this.positionMs,
      required this.lastPlayed,
      required this.isFinished,
      required this.isSynced});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    if (!nullToAbsent || type != null) {
      map['type'] = Variable<String>(type);
    }
    if (!nullToAbsent || primaryImageTag != null) {
      map['primary_image_tag'] = Variable<String>(primaryImageTag);
    }
    if (!nullToAbsent || backdropImageTag != null) {
      map['backdrop_image_tag'] = Variable<String>(backdropImageTag);
    }
    if (!nullToAbsent || seriesName != null) {
      map['series_name'] = Variable<String>(seriesName);
    }
    if (!nullToAbsent || seriesId != null) {
      map['series_id'] = Variable<String>(seriesId);
    }
    if (!nullToAbsent || seasonNumber != null) {
      map['season_number'] = Variable<int>(seasonNumber);
    }
    if (!nullToAbsent || episodeNumber != null) {
      map['episode_number'] = Variable<int>(episodeNumber);
    }
    map['position_ms'] = Variable<int>(positionMs);
    map['last_played'] = Variable<DateTime>(lastPlayed);
    map['is_finished'] = Variable<bool>(isFinished);
    map['is_synced'] = Variable<bool>(isSynced);
    return map;
  }

  PlaybackHistoriesCompanion toCompanion(bool nullToAbsent) {
    return PlaybackHistoriesCompanion(
      itemId: Value(itemId),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      type: type == null && nullToAbsent ? const Value.absent() : Value(type),
      primaryImageTag: primaryImageTag == null && nullToAbsent
          ? const Value.absent()
          : Value(primaryImageTag),
      backdropImageTag: backdropImageTag == null && nullToAbsent
          ? const Value.absent()
          : Value(backdropImageTag),
      seriesName: seriesName == null && nullToAbsent
          ? const Value.absent()
          : Value(seriesName),
      seriesId: seriesId == null && nullToAbsent
          ? const Value.absent()
          : Value(seriesId),
      seasonNumber: seasonNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(seasonNumber),
      episodeNumber: episodeNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(episodeNumber),
      positionMs: Value(positionMs),
      lastPlayed: Value(lastPlayed),
      isFinished: Value(isFinished),
      isSynced: Value(isSynced),
    );
  }

  factory PlaybackHistoryData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaybackHistoryData(
      itemId: serializer.fromJson<String>(json['itemId']),
      name: serializer.fromJson<String?>(json['name']),
      type: serializer.fromJson<String?>(json['type']),
      primaryImageTag: serializer.fromJson<String?>(json['primaryImageTag']),
      backdropImageTag: serializer.fromJson<String?>(json['backdropImageTag']),
      seriesName: serializer.fromJson<String?>(json['seriesName']),
      seriesId: serializer.fromJson<String?>(json['seriesId']),
      seasonNumber: serializer.fromJson<int?>(json['seasonNumber']),
      episodeNumber: serializer.fromJson<int?>(json['episodeNumber']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
      lastPlayed: serializer.fromJson<DateTime>(json['lastPlayed']),
      isFinished: serializer.fromJson<bool>(json['isFinished']),
      isSynced: serializer.fromJson<bool>(json['isSynced']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'itemId': serializer.toJson<String>(itemId),
      'name': serializer.toJson<String?>(name),
      'type': serializer.toJson<String?>(type),
      'primaryImageTag': serializer.toJson<String?>(primaryImageTag),
      'backdropImageTag': serializer.toJson<String?>(backdropImageTag),
      'seriesName': serializer.toJson<String?>(seriesName),
      'seriesId': serializer.toJson<String?>(seriesId),
      'seasonNumber': serializer.toJson<int?>(seasonNumber),
      'episodeNumber': serializer.toJson<int?>(episodeNumber),
      'positionMs': serializer.toJson<int>(positionMs),
      'lastPlayed': serializer.toJson<DateTime>(lastPlayed),
      'isFinished': serializer.toJson<bool>(isFinished),
      'isSynced': serializer.toJson<bool>(isSynced),
    };
  }

  PlaybackHistoryData copyWith(
          {String? itemId,
          Value<String?> name = const Value.absent(),
          Value<String?> type = const Value.absent(),
          Value<String?> primaryImageTag = const Value.absent(),
          Value<String?> backdropImageTag = const Value.absent(),
          Value<String?> seriesName = const Value.absent(),
          Value<String?> seriesId = const Value.absent(),
          Value<int?> seasonNumber = const Value.absent(),
          Value<int?> episodeNumber = const Value.absent(),
          int? positionMs,
          DateTime? lastPlayed,
          bool? isFinished,
          bool? isSynced}) =>
      PlaybackHistoryData(
        itemId: itemId ?? this.itemId,
        name: name.present ? name.value : this.name,
        type: type.present ? type.value : this.type,
        primaryImageTag: primaryImageTag.present
            ? primaryImageTag.value
            : this.primaryImageTag,
        backdropImageTag: backdropImageTag.present
            ? backdropImageTag.value
            : this.backdropImageTag,
        seriesName: seriesName.present ? seriesName.value : this.seriesName,
        seriesId: seriesId.present ? seriesId.value : this.seriesId,
        seasonNumber:
            seasonNumber.present ? seasonNumber.value : this.seasonNumber,
        episodeNumber:
            episodeNumber.present ? episodeNumber.value : this.episodeNumber,
        positionMs: positionMs ?? this.positionMs,
        lastPlayed: lastPlayed ?? this.lastPlayed,
        isFinished: isFinished ?? this.isFinished,
        isSynced: isSynced ?? this.isSynced,
      );
  PlaybackHistoryData copyWithCompanion(PlaybackHistoriesCompanion data) {
    return PlaybackHistoryData(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      primaryImageTag: data.primaryImageTag.present
          ? data.primaryImageTag.value
          : this.primaryImageTag,
      backdropImageTag: data.backdropImageTag.present
          ? data.backdropImageTag.value
          : this.backdropImageTag,
      seriesName:
          data.seriesName.present ? data.seriesName.value : this.seriesName,
      seriesId: data.seriesId.present ? data.seriesId.value : this.seriesId,
      seasonNumber: data.seasonNumber.present
          ? data.seasonNumber.value
          : this.seasonNumber,
      episodeNumber: data.episodeNumber.present
          ? data.episodeNumber.value
          : this.episodeNumber,
      positionMs:
          data.positionMs.present ? data.positionMs.value : this.positionMs,
      lastPlayed:
          data.lastPlayed.present ? data.lastPlayed.value : this.lastPlayed,
      isFinished:
          data.isFinished.present ? data.isFinished.value : this.isFinished,
      isSynced: data.isSynced.present ? data.isSynced.value : this.isSynced,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackHistoryData(')
          ..write('itemId: $itemId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('primaryImageTag: $primaryImageTag, ')
          ..write('backdropImageTag: $backdropImageTag, ')
          ..write('seriesName: $seriesName, ')
          ..write('seriesId: $seriesId, ')
          ..write('seasonNumber: $seasonNumber, ')
          ..write('episodeNumber: $episodeNumber, ')
          ..write('positionMs: $positionMs, ')
          ..write('lastPlayed: $lastPlayed, ')
          ..write('isFinished: $isFinished, ')
          ..write('isSynced: $isSynced')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      itemId,
      name,
      type,
      primaryImageTag,
      backdropImageTag,
      seriesName,
      seriesId,
      seasonNumber,
      episodeNumber,
      positionMs,
      lastPlayed,
      isFinished,
      isSynced);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaybackHistoryData &&
          other.itemId == this.itemId &&
          other.name == this.name &&
          other.type == this.type &&
          other.primaryImageTag == this.primaryImageTag &&
          other.backdropImageTag == this.backdropImageTag &&
          other.seriesName == this.seriesName &&
          other.seriesId == this.seriesId &&
          other.seasonNumber == this.seasonNumber &&
          other.episodeNumber == this.episodeNumber &&
          other.positionMs == this.positionMs &&
          other.lastPlayed == this.lastPlayed &&
          other.isFinished == this.isFinished &&
          other.isSynced == this.isSynced);
}

class PlaybackHistoriesCompanion extends UpdateCompanion<PlaybackHistoryData> {
  final Value<String> itemId;
  final Value<String?> name;
  final Value<String?> type;
  final Value<String?> primaryImageTag;
  final Value<String?> backdropImageTag;
  final Value<String?> seriesName;
  final Value<String?> seriesId;
  final Value<int?> seasonNumber;
  final Value<int?> episodeNumber;
  final Value<int> positionMs;
  final Value<DateTime> lastPlayed;
  final Value<bool> isFinished;
  final Value<bool> isSynced;
  final Value<int> rowid;
  const PlaybackHistoriesCompanion({
    this.itemId = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.primaryImageTag = const Value.absent(),
    this.backdropImageTag = const Value.absent(),
    this.seriesName = const Value.absent(),
    this.seriesId = const Value.absent(),
    this.seasonNumber = const Value.absent(),
    this.episodeNumber = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.lastPlayed = const Value.absent(),
    this.isFinished = const Value.absent(),
    this.isSynced = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlaybackHistoriesCompanion.insert({
    required String itemId,
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.primaryImageTag = const Value.absent(),
    this.backdropImageTag = const Value.absent(),
    this.seriesName = const Value.absent(),
    this.seriesId = const Value.absent(),
    this.seasonNumber = const Value.absent(),
    this.episodeNumber = const Value.absent(),
    this.positionMs = const Value.absent(),
    required DateTime lastPlayed,
    this.isFinished = const Value.absent(),
    this.isSynced = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : itemId = Value(itemId),
        lastPlayed = Value(lastPlayed);
  static Insertable<PlaybackHistoryData> custom({
    Expression<String>? itemId,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? primaryImageTag,
    Expression<String>? backdropImageTag,
    Expression<String>? seriesName,
    Expression<String>? seriesId,
    Expression<int>? seasonNumber,
    Expression<int>? episodeNumber,
    Expression<int>? positionMs,
    Expression<DateTime>? lastPlayed,
    Expression<bool>? isFinished,
    Expression<bool>? isSynced,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (primaryImageTag != null) 'primary_image_tag': primaryImageTag,
      if (backdropImageTag != null) 'backdrop_image_tag': backdropImageTag,
      if (seriesName != null) 'series_name': seriesName,
      if (seriesId != null) 'series_id': seriesId,
      if (seasonNumber != null) 'season_number': seasonNumber,
      if (episodeNumber != null) 'episode_number': episodeNumber,
      if (positionMs != null) 'position_ms': positionMs,
      if (lastPlayed != null) 'last_played': lastPlayed,
      if (isFinished != null) 'is_finished': isFinished,
      if (isSynced != null) 'is_synced': isSynced,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlaybackHistoriesCompanion copyWith(
      {Value<String>? itemId,
      Value<String?>? name,
      Value<String?>? type,
      Value<String?>? primaryImageTag,
      Value<String?>? backdropImageTag,
      Value<String?>? seriesName,
      Value<String?>? seriesId,
      Value<int?>? seasonNumber,
      Value<int?>? episodeNumber,
      Value<int>? positionMs,
      Value<DateTime>? lastPlayed,
      Value<bool>? isFinished,
      Value<bool>? isSynced,
      Value<int>? rowid}) {
    return PlaybackHistoriesCompanion(
      itemId: itemId ?? this.itemId,
      name: name ?? this.name,
      type: type ?? this.type,
      primaryImageTag: primaryImageTag ?? this.primaryImageTag,
      backdropImageTag: backdropImageTag ?? this.backdropImageTag,
      seriesName: seriesName ?? this.seriesName,
      seriesId: seriesId ?? this.seriesId,
      seasonNumber: seasonNumber ?? this.seasonNumber,
      episodeNumber: episodeNumber ?? this.episodeNumber,
      positionMs: positionMs ?? this.positionMs,
      lastPlayed: lastPlayed ?? this.lastPlayed,
      isFinished: isFinished ?? this.isFinished,
      isSynced: isSynced ?? this.isSynced,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (primaryImageTag.present) {
      map['primary_image_tag'] = Variable<String>(primaryImageTag.value);
    }
    if (backdropImageTag.present) {
      map['backdrop_image_tag'] = Variable<String>(backdropImageTag.value);
    }
    if (seriesName.present) {
      map['series_name'] = Variable<String>(seriesName.value);
    }
    if (seriesId.present) {
      map['series_id'] = Variable<String>(seriesId.value);
    }
    if (seasonNumber.present) {
      map['season_number'] = Variable<int>(seasonNumber.value);
    }
    if (episodeNumber.present) {
      map['episode_number'] = Variable<int>(episodeNumber.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    if (lastPlayed.present) {
      map['last_played'] = Variable<DateTime>(lastPlayed.value);
    }
    if (isFinished.present) {
      map['is_finished'] = Variable<bool>(isFinished.value);
    }
    if (isSynced.present) {
      map['is_synced'] = Variable<bool>(isSynced.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackHistoriesCompanion(')
          ..write('itemId: $itemId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('primaryImageTag: $primaryImageTag, ')
          ..write('backdropImageTag: $backdropImageTag, ')
          ..write('seriesName: $seriesName, ')
          ..write('seriesId: $seriesId, ')
          ..write('seasonNumber: $seasonNumber, ')
          ..write('episodeNumber: $episodeNumber, ')
          ..write('positionMs: $positionMs, ')
          ..write('lastPlayed: $lastPlayed, ')
          ..write('isFinished: $isFinished, ')
          ..write('isSynced: $isSynced, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlayerSettingsTable extends PlayerSettings
    with TableInfo<$PlayerSettingsTable, PlayerSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlayerSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _settingKeyMeta =
      const VerificationMeta('settingKey');
  @override
  late final GeneratedColumn<String> settingKey = GeneratedColumn<String>(
      'setting_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _settingValueMeta =
      const VerificationMeta('settingValue');
  @override
  late final GeneratedColumn<String> settingValue = GeneratedColumn<String>(
      'setting_value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [settingKey, settingValue];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'player_settings';
  @override
  VerificationContext validateIntegrity(Insertable<PlayerSetting> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('setting_key')) {
      context.handle(
          _settingKeyMeta,
          settingKey.isAcceptableOrUnknown(
              data['setting_key']!, _settingKeyMeta));
    } else if (isInserting) {
      context.missing(_settingKeyMeta);
    }
    if (data.containsKey('setting_value')) {
      context.handle(
          _settingValueMeta,
          settingValue.isAcceptableOrUnknown(
              data['setting_value']!, _settingValueMeta));
    } else if (isInserting) {
      context.missing(_settingValueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {settingKey};
  @override
  PlayerSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlayerSetting(
      settingKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}setting_key'])!,
      settingValue: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}setting_value'])!,
    );
  }

  @override
  $PlayerSettingsTable createAlias(String alias) {
    return $PlayerSettingsTable(attachedDatabase, alias);
  }
}

class PlayerSetting extends DataClass implements Insertable<PlayerSetting> {
  final String settingKey;
  final String settingValue;
  const PlayerSetting({required this.settingKey, required this.settingValue});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['setting_key'] = Variable<String>(settingKey);
    map['setting_value'] = Variable<String>(settingValue);
    return map;
  }

  PlayerSettingsCompanion toCompanion(bool nullToAbsent) {
    return PlayerSettingsCompanion(
      settingKey: Value(settingKey),
      settingValue: Value(settingValue),
    );
  }

  factory PlayerSetting.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlayerSetting(
      settingKey: serializer.fromJson<String>(json['settingKey']),
      settingValue: serializer.fromJson<String>(json['settingValue']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'settingKey': serializer.toJson<String>(settingKey),
      'settingValue': serializer.toJson<String>(settingValue),
    };
  }

  PlayerSetting copyWith({String? settingKey, String? settingValue}) =>
      PlayerSetting(
        settingKey: settingKey ?? this.settingKey,
        settingValue: settingValue ?? this.settingValue,
      );
  PlayerSetting copyWithCompanion(PlayerSettingsCompanion data) {
    return PlayerSetting(
      settingKey:
          data.settingKey.present ? data.settingKey.value : this.settingKey,
      settingValue: data.settingValue.present
          ? data.settingValue.value
          : this.settingValue,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlayerSetting(')
          ..write('settingKey: $settingKey, ')
          ..write('settingValue: $settingValue')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(settingKey, settingValue);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlayerSetting &&
          other.settingKey == this.settingKey &&
          other.settingValue == this.settingValue);
}

class PlayerSettingsCompanion extends UpdateCompanion<PlayerSetting> {
  final Value<String> settingKey;
  final Value<String> settingValue;
  final Value<int> rowid;
  const PlayerSettingsCompanion({
    this.settingKey = const Value.absent(),
    this.settingValue = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlayerSettingsCompanion.insert({
    required String settingKey,
    required String settingValue,
    this.rowid = const Value.absent(),
  })  : settingKey = Value(settingKey),
        settingValue = Value(settingValue);
  static Insertable<PlayerSetting> custom({
    Expression<String>? settingKey,
    Expression<String>? settingValue,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (settingKey != null) 'setting_key': settingKey,
      if (settingValue != null) 'setting_value': settingValue,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlayerSettingsCompanion copyWith(
      {Value<String>? settingKey,
      Value<String>? settingValue,
      Value<int>? rowid}) {
    return PlayerSettingsCompanion(
      settingKey: settingKey ?? this.settingKey,
      settingValue: settingValue ?? this.settingValue,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (settingKey.present) {
      map['setting_key'] = Variable<String>(settingKey.value);
    }
    if (settingValue.present) {
      map['setting_value'] = Variable<String>(settingValue.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlayerSettingsCompanion(')
          ..write('settingKey: $settingKey, ')
          ..write('settingValue: $settingValue, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CacheObjectsTable extends CacheObjects
    with TableInfo<$CacheObjectsTable, CacheObjectData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CacheObjectsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
      'url', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _eTagMeta = const VerificationMeta('eTag');
  @override
  late final GeneratedColumn<String> eTag = GeneratedColumn<String>(
      'e_tag', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _validTillMeta =
      const VerificationMeta('validTill');
  @override
  late final GeneratedColumn<DateTime> validTill = GeneratedColumn<DateTime>(
      'valid_till', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _touchedMeta =
      const VerificationMeta('touched');
  @override
  late final GeneratedColumn<DateTime> touched = GeneratedColumn<DateTime>(
      'touched', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _lengthMeta = const VerificationMeta('length');
  @override
  late final GeneratedColumn<int> length = GeneratedColumn<int>(
      'length', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _relativePathMeta =
      const VerificationMeta('relativePath');
  @override
  late final GeneratedColumn<String> relativePath = GeneratedColumn<String>(
      'relative_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, url, key, eTag, validTill, touched, length, relativePath];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cache_objects';
  @override
  VerificationContext validateIntegrity(Insertable<CacheObjectData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('url')) {
      context.handle(
          _urlMeta, url.isAcceptableOrUnknown(data['url']!, _urlMeta));
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('e_tag')) {
      context.handle(
          _eTagMeta, eTag.isAcceptableOrUnknown(data['e_tag']!, _eTagMeta));
    }
    if (data.containsKey('valid_till')) {
      context.handle(_validTillMeta,
          validTill.isAcceptableOrUnknown(data['valid_till']!, _validTillMeta));
    }
    if (data.containsKey('touched')) {
      context.handle(_touchedMeta,
          touched.isAcceptableOrUnknown(data['touched']!, _touchedMeta));
    }
    if (data.containsKey('length')) {
      context.handle(_lengthMeta,
          length.isAcceptableOrUnknown(data['length']!, _lengthMeta));
    }
    if (data.containsKey('relative_path')) {
      context.handle(
          _relativePathMeta,
          relativePath.isAcceptableOrUnknown(
              data['relative_path']!, _relativePathMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CacheObjectData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CacheObjectData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      url: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}url'])!,
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      eTag: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}e_tag']),
      validTill: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}valid_till']),
      touched: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}touched']),
      length: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}length']),
      relativePath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}relative_path']),
    );
  }

  @override
  $CacheObjectsTable createAlias(String alias) {
    return $CacheObjectsTable(attachedDatabase, alias);
  }
}

class CacheObjectData extends DataClass implements Insertable<CacheObjectData> {
  final int id;
  final String url;
  final String key;
  final String? eTag;
  final DateTime? validTill;
  final DateTime? touched;
  final int? length;
  final String? relativePath;
  const CacheObjectData(
      {required this.id,
      required this.url,
      required this.key,
      this.eTag,
      this.validTill,
      this.touched,
      this.length,
      this.relativePath});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['url'] = Variable<String>(url);
    map['key'] = Variable<String>(key);
    if (!nullToAbsent || eTag != null) {
      map['e_tag'] = Variable<String>(eTag);
    }
    if (!nullToAbsent || validTill != null) {
      map['valid_till'] = Variable<DateTime>(validTill);
    }
    if (!nullToAbsent || touched != null) {
      map['touched'] = Variable<DateTime>(touched);
    }
    if (!nullToAbsent || length != null) {
      map['length'] = Variable<int>(length);
    }
    if (!nullToAbsent || relativePath != null) {
      map['relative_path'] = Variable<String>(relativePath);
    }
    return map;
  }

  CacheObjectsCompanion toCompanion(bool nullToAbsent) {
    return CacheObjectsCompanion(
      id: Value(id),
      url: Value(url),
      key: Value(key),
      eTag: eTag == null && nullToAbsent ? const Value.absent() : Value(eTag),
      validTill: validTill == null && nullToAbsent
          ? const Value.absent()
          : Value(validTill),
      touched: touched == null && nullToAbsent
          ? const Value.absent()
          : Value(touched),
      length:
          length == null && nullToAbsent ? const Value.absent() : Value(length),
      relativePath: relativePath == null && nullToAbsent
          ? const Value.absent()
          : Value(relativePath),
    );
  }

  factory CacheObjectData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CacheObjectData(
      id: serializer.fromJson<int>(json['id']),
      url: serializer.fromJson<String>(json['url']),
      key: serializer.fromJson<String>(json['key']),
      eTag: serializer.fromJson<String?>(json['eTag']),
      validTill: serializer.fromJson<DateTime?>(json['validTill']),
      touched: serializer.fromJson<DateTime?>(json['touched']),
      length: serializer.fromJson<int?>(json['length']),
      relativePath: serializer.fromJson<String?>(json['relativePath']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'url': serializer.toJson<String>(url),
      'key': serializer.toJson<String>(key),
      'eTag': serializer.toJson<String?>(eTag),
      'validTill': serializer.toJson<DateTime?>(validTill),
      'touched': serializer.toJson<DateTime?>(touched),
      'length': serializer.toJson<int?>(length),
      'relativePath': serializer.toJson<String?>(relativePath),
    };
  }

  CacheObjectData copyWith(
          {int? id,
          String? url,
          String? key,
          Value<String?> eTag = const Value.absent(),
          Value<DateTime?> validTill = const Value.absent(),
          Value<DateTime?> touched = const Value.absent(),
          Value<int?> length = const Value.absent(),
          Value<String?> relativePath = const Value.absent()}) =>
      CacheObjectData(
        id: id ?? this.id,
        url: url ?? this.url,
        key: key ?? this.key,
        eTag: eTag.present ? eTag.value : this.eTag,
        validTill: validTill.present ? validTill.value : this.validTill,
        touched: touched.present ? touched.value : this.touched,
        length: length.present ? length.value : this.length,
        relativePath:
            relativePath.present ? relativePath.value : this.relativePath,
      );
  CacheObjectData copyWithCompanion(CacheObjectsCompanion data) {
    return CacheObjectData(
      id: data.id.present ? data.id.value : this.id,
      url: data.url.present ? data.url.value : this.url,
      key: data.key.present ? data.key.value : this.key,
      eTag: data.eTag.present ? data.eTag.value : this.eTag,
      validTill: data.validTill.present ? data.validTill.value : this.validTill,
      touched: data.touched.present ? data.touched.value : this.touched,
      length: data.length.present ? data.length.value : this.length,
      relativePath: data.relativePath.present
          ? data.relativePath.value
          : this.relativePath,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CacheObjectData(')
          ..write('id: $id, ')
          ..write('url: $url, ')
          ..write('key: $key, ')
          ..write('eTag: $eTag, ')
          ..write('validTill: $validTill, ')
          ..write('touched: $touched, ')
          ..write('length: $length, ')
          ..write('relativePath: $relativePath')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, url, key, eTag, validTill, touched, length, relativePath);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CacheObjectData &&
          other.id == this.id &&
          other.url == this.url &&
          other.key == this.key &&
          other.eTag == this.eTag &&
          other.validTill == this.validTill &&
          other.touched == this.touched &&
          other.length == this.length &&
          other.relativePath == this.relativePath);
}

class CacheObjectsCompanion extends UpdateCompanion<CacheObjectData> {
  final Value<int> id;
  final Value<String> url;
  final Value<String> key;
  final Value<String?> eTag;
  final Value<DateTime?> validTill;
  final Value<DateTime?> touched;
  final Value<int?> length;
  final Value<String?> relativePath;
  const CacheObjectsCompanion({
    this.id = const Value.absent(),
    this.url = const Value.absent(),
    this.key = const Value.absent(),
    this.eTag = const Value.absent(),
    this.validTill = const Value.absent(),
    this.touched = const Value.absent(),
    this.length = const Value.absent(),
    this.relativePath = const Value.absent(),
  });
  CacheObjectsCompanion.insert({
    this.id = const Value.absent(),
    required String url,
    required String key,
    this.eTag = const Value.absent(),
    this.validTill = const Value.absent(),
    this.touched = const Value.absent(),
    this.length = const Value.absent(),
    this.relativePath = const Value.absent(),
  })  : url = Value(url),
        key = Value(key);
  static Insertable<CacheObjectData> custom({
    Expression<int>? id,
    Expression<String>? url,
    Expression<String>? key,
    Expression<String>? eTag,
    Expression<DateTime>? validTill,
    Expression<DateTime>? touched,
    Expression<int>? length,
    Expression<String>? relativePath,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (url != null) 'url': url,
      if (key != null) 'key': key,
      if (eTag != null) 'e_tag': eTag,
      if (validTill != null) 'valid_till': validTill,
      if (touched != null) 'touched': touched,
      if (length != null) 'length': length,
      if (relativePath != null) 'relative_path': relativePath,
    });
  }

  CacheObjectsCompanion copyWith(
      {Value<int>? id,
      Value<String>? url,
      Value<String>? key,
      Value<String?>? eTag,
      Value<DateTime?>? validTill,
      Value<DateTime?>? touched,
      Value<int?>? length,
      Value<String?>? relativePath}) {
    return CacheObjectsCompanion(
      id: id ?? this.id,
      url: url ?? this.url,
      key: key ?? this.key,
      eTag: eTag ?? this.eTag,
      validTill: validTill ?? this.validTill,
      touched: touched ?? this.touched,
      length: length ?? this.length,
      relativePath: relativePath ?? this.relativePath,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (eTag.present) {
      map['e_tag'] = Variable<String>(eTag.value);
    }
    if (validTill.present) {
      map['valid_till'] = Variable<DateTime>(validTill.value);
    }
    if (touched.present) {
      map['touched'] = Variable<DateTime>(touched.value);
    }
    if (length.present) {
      map['length'] = Variable<int>(length.value);
    }
    if (relativePath.present) {
      map['relative_path'] = Variable<String>(relativePath.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CacheObjectsCompanion(')
          ..write('id: $id, ')
          ..write('url: $url, ')
          ..write('key: $key, ')
          ..write('eTag: $eTag, ')
          ..write('validTill: $validTill, ')
          ..write('touched: $touched, ')
          ..write('length: $length, ')
          ..write('relativePath: $relativePath')
          ..write(')'))
        .toString();
  }
}

class $LocalItemsTable extends LocalItems
    with TableInfo<$LocalItemsTable, LocalItemData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _serverIdMeta =
      const VerificationMeta('serverId');
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
      'server_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _parentIdMeta =
      const VerificationMeta('parentId');
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
      'parent_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _seriesIdMeta =
      const VerificationMeta('seriesId');
  @override
  late final GeneratedColumn<String> seriesId = GeneratedColumn<String>(
      'series_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _overviewMeta =
      const VerificationMeta('overview');
  @override
  late final GeneratedColumn<String> overview = GeneratedColumn<String>(
      'overview', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _communityRatingMeta =
      const VerificationMeta('communityRating');
  @override
  late final GeneratedColumn<double> communityRating = GeneratedColumn<double>(
      'community_rating', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _productionYearMeta =
      const VerificationMeta('productionYear');
  @override
  late final GeneratedColumn<int> productionYear = GeneratedColumn<int>(
      'production_year', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _indexNumberMeta =
      const VerificationMeta('indexNumber');
  @override
  late final GeneratedColumn<int> indexNumber = GeneratedColumn<int>(
      'index_number', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _parentIndexNumberMeta =
      const VerificationMeta('parentIndexNumber');
  @override
  late final GeneratedColumn<int> parentIndexNumber = GeneratedColumn<int>(
      'parent_index_number', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _runTimeTicksMeta =
      const VerificationMeta('runTimeTicks');
  @override
  late final GeneratedColumn<int> runTimeTicks = GeneratedColumn<int>(
      'run_time_ticks', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _imageTagsMeta =
      const VerificationMeta('imageTags');
  @override
  late final GeneratedColumn<String> imageTags = GeneratedColumn<String>(
      'image_tags', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _backdropImageTagsMeta =
      const VerificationMeta('backdropImageTags');
  @override
  late final GeneratedColumn<String> backdropImageTags =
      GeneratedColumn<String>('backdrop_image_tags', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _userDataMeta =
      const VerificationMeta('userData');
  @override
  late final GeneratedColumn<String> userData = GeneratedColumn<String>(
      'user_data', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _mediaSourcesMeta =
      const VerificationMeta('mediaSources');
  @override
  late final GeneratedColumn<String> mediaSources = GeneratedColumn<String>(
      'media_sources', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _providerIdsMeta =
      const VerificationMeta('providerIds');
  @override
  late final GeneratedColumn<String> providerIds = GeneratedColumn<String>(
      'provider_ids', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _lastSyncedMeta =
      const VerificationMeta('lastSynced');
  @override
  late final GeneratedColumn<DateTime> lastSynced = GeneratedColumn<DateTime>(
      'last_synced', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        serverId,
        parentId,
        seriesId,
        name,
        type,
        overview,
        communityRating,
        productionYear,
        indexNumber,
        parentIndexNumber,
        runTimeTicks,
        imageTags,
        backdropImageTags,
        userData,
        mediaSources,
        providerIds,
        lastSynced
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_items';
  @override
  VerificationContext validateIntegrity(Insertable<LocalItemData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('server_id')) {
      context.handle(_serverIdMeta,
          serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta));
    }
    if (data.containsKey('parent_id')) {
      context.handle(_parentIdMeta,
          parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta));
    }
    if (data.containsKey('series_id')) {
      context.handle(_seriesIdMeta,
          seriesId.isAcceptableOrUnknown(data['series_id']!, _seriesIdMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('overview')) {
      context.handle(_overviewMeta,
          overview.isAcceptableOrUnknown(data['overview']!, _overviewMeta));
    }
    if (data.containsKey('community_rating')) {
      context.handle(
          _communityRatingMeta,
          communityRating.isAcceptableOrUnknown(
              data['community_rating']!, _communityRatingMeta));
    }
    if (data.containsKey('production_year')) {
      context.handle(
          _productionYearMeta,
          productionYear.isAcceptableOrUnknown(
              data['production_year']!, _productionYearMeta));
    }
    if (data.containsKey('index_number')) {
      context.handle(
          _indexNumberMeta,
          indexNumber.isAcceptableOrUnknown(
              data['index_number']!, _indexNumberMeta));
    }
    if (data.containsKey('parent_index_number')) {
      context.handle(
          _parentIndexNumberMeta,
          parentIndexNumber.isAcceptableOrUnknown(
              data['parent_index_number']!, _parentIndexNumberMeta));
    }
    if (data.containsKey('run_time_ticks')) {
      context.handle(
          _runTimeTicksMeta,
          runTimeTicks.isAcceptableOrUnknown(
              data['run_time_ticks']!, _runTimeTicksMeta));
    }
    if (data.containsKey('image_tags')) {
      context.handle(_imageTagsMeta,
          imageTags.isAcceptableOrUnknown(data['image_tags']!, _imageTagsMeta));
    }
    if (data.containsKey('backdrop_image_tags')) {
      context.handle(
          _backdropImageTagsMeta,
          backdropImageTags.isAcceptableOrUnknown(
              data['backdrop_image_tags']!, _backdropImageTagsMeta));
    }
    if (data.containsKey('user_data')) {
      context.handle(_userDataMeta,
          userData.isAcceptableOrUnknown(data['user_data']!, _userDataMeta));
    }
    if (data.containsKey('media_sources')) {
      context.handle(
          _mediaSourcesMeta,
          mediaSources.isAcceptableOrUnknown(
              data['media_sources']!, _mediaSourcesMeta));
    }
    if (data.containsKey('provider_ids')) {
      context.handle(
          _providerIdsMeta,
          providerIds.isAcceptableOrUnknown(
              data['provider_ids']!, _providerIdsMeta));
    }
    if (data.containsKey('last_synced')) {
      context.handle(
          _lastSyncedMeta,
          lastSynced.isAcceptableOrUnknown(
              data['last_synced']!, _lastSyncedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalItemData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalItemData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      serverId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}server_id']),
      parentId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}parent_id']),
      seriesId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}series_id']),
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      overview: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}overview']),
      communityRating: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}community_rating']),
      productionYear: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}production_year']),
      indexNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}index_number']),
      parentIndexNumber: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}parent_index_number']),
      runTimeTicks: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}run_time_ticks']),
      imageTags: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}image_tags']),
      backdropImageTags: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}backdrop_image_tags']),
      userData: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_data']),
      mediaSources: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}media_sources']),
      providerIds: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}provider_ids']),
      lastSynced: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}last_synced'])!,
    );
  }

  @override
  $LocalItemsTable createAlias(String alias) {
    return $LocalItemsTable(attachedDatabase, alias);
  }
}

class LocalItemData extends DataClass implements Insertable<LocalItemData> {
  final String id;
  final String? serverId;
  final String? parentId;
  final String? seriesId;
  final String name;
  final String type;
  final String? overview;
  final double? communityRating;
  final int? productionYear;
  final int? indexNumber;
  final int? parentIndexNumber;
  final int? runTimeTicks;
  final String? imageTags;
  final String? backdropImageTags;
  final String? userData;
  final String? mediaSources;
  final String? providerIds;
  final DateTime lastSynced;
  const LocalItemData(
      {required this.id,
      this.serverId,
      this.parentId,
      this.seriesId,
      required this.name,
      required this.type,
      this.overview,
      this.communityRating,
      this.productionYear,
      this.indexNumber,
      this.parentIndexNumber,
      this.runTimeTicks,
      this.imageTags,
      this.backdropImageTags,
      this.userData,
      this.mediaSources,
      this.providerIds,
      required this.lastSynced});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || serverId != null) {
      map['server_id'] = Variable<String>(serverId);
    }
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    if (!nullToAbsent || seriesId != null) {
      map['series_id'] = Variable<String>(seriesId);
    }
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || overview != null) {
      map['overview'] = Variable<String>(overview);
    }
    if (!nullToAbsent || communityRating != null) {
      map['community_rating'] = Variable<double>(communityRating);
    }
    if (!nullToAbsent || productionYear != null) {
      map['production_year'] = Variable<int>(productionYear);
    }
    if (!nullToAbsent || indexNumber != null) {
      map['index_number'] = Variable<int>(indexNumber);
    }
    if (!nullToAbsent || parentIndexNumber != null) {
      map['parent_index_number'] = Variable<int>(parentIndexNumber);
    }
    if (!nullToAbsent || runTimeTicks != null) {
      map['run_time_ticks'] = Variable<int>(runTimeTicks);
    }
    if (!nullToAbsent || imageTags != null) {
      map['image_tags'] = Variable<String>(imageTags);
    }
    if (!nullToAbsent || backdropImageTags != null) {
      map['backdrop_image_tags'] = Variable<String>(backdropImageTags);
    }
    if (!nullToAbsent || userData != null) {
      map['user_data'] = Variable<String>(userData);
    }
    if (!nullToAbsent || mediaSources != null) {
      map['media_sources'] = Variable<String>(mediaSources);
    }
    if (!nullToAbsent || providerIds != null) {
      map['provider_ids'] = Variable<String>(providerIds);
    }
    map['last_synced'] = Variable<DateTime>(lastSynced);
    return map;
  }

  LocalItemsCompanion toCompanion(bool nullToAbsent) {
    return LocalItemsCompanion(
      id: Value(id),
      serverId: serverId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverId),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      seriesId: seriesId == null && nullToAbsent
          ? const Value.absent()
          : Value(seriesId),
      name: Value(name),
      type: Value(type),
      overview: overview == null && nullToAbsent
          ? const Value.absent()
          : Value(overview),
      communityRating: communityRating == null && nullToAbsent
          ? const Value.absent()
          : Value(communityRating),
      productionYear: productionYear == null && nullToAbsent
          ? const Value.absent()
          : Value(productionYear),
      indexNumber: indexNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(indexNumber),
      parentIndexNumber: parentIndexNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(parentIndexNumber),
      runTimeTicks: runTimeTicks == null && nullToAbsent
          ? const Value.absent()
          : Value(runTimeTicks),
      imageTags: imageTags == null && nullToAbsent
          ? const Value.absent()
          : Value(imageTags),
      backdropImageTags: backdropImageTags == null && nullToAbsent
          ? const Value.absent()
          : Value(backdropImageTags),
      userData: userData == null && nullToAbsent
          ? const Value.absent()
          : Value(userData),
      mediaSources: mediaSources == null && nullToAbsent
          ? const Value.absent()
          : Value(mediaSources),
      providerIds: providerIds == null && nullToAbsent
          ? const Value.absent()
          : Value(providerIds),
      lastSynced: Value(lastSynced),
    );
  }

  factory LocalItemData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalItemData(
      id: serializer.fromJson<String>(json['id']),
      serverId: serializer.fromJson<String?>(json['serverId']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      seriesId: serializer.fromJson<String?>(json['seriesId']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      overview: serializer.fromJson<String?>(json['overview']),
      communityRating: serializer.fromJson<double?>(json['communityRating']),
      productionYear: serializer.fromJson<int?>(json['productionYear']),
      indexNumber: serializer.fromJson<int?>(json['indexNumber']),
      parentIndexNumber: serializer.fromJson<int?>(json['parentIndexNumber']),
      runTimeTicks: serializer.fromJson<int?>(json['runTimeTicks']),
      imageTags: serializer.fromJson<String?>(json['imageTags']),
      backdropImageTags:
          serializer.fromJson<String?>(json['backdropImageTags']),
      userData: serializer.fromJson<String?>(json['userData']),
      mediaSources: serializer.fromJson<String?>(json['mediaSources']),
      providerIds: serializer.fromJson<String?>(json['providerIds']),
      lastSynced: serializer.fromJson<DateTime>(json['lastSynced']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'serverId': serializer.toJson<String?>(serverId),
      'parentId': serializer.toJson<String?>(parentId),
      'seriesId': serializer.toJson<String?>(seriesId),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'overview': serializer.toJson<String?>(overview),
      'communityRating': serializer.toJson<double?>(communityRating),
      'productionYear': serializer.toJson<int?>(productionYear),
      'indexNumber': serializer.toJson<int?>(indexNumber),
      'parentIndexNumber': serializer.toJson<int?>(parentIndexNumber),
      'runTimeTicks': serializer.toJson<int?>(runTimeTicks),
      'imageTags': serializer.toJson<String?>(imageTags),
      'backdropImageTags': serializer.toJson<String?>(backdropImageTags),
      'userData': serializer.toJson<String?>(userData),
      'mediaSources': serializer.toJson<String?>(mediaSources),
      'providerIds': serializer.toJson<String?>(providerIds),
      'lastSynced': serializer.toJson<DateTime>(lastSynced),
    };
  }

  LocalItemData copyWith(
          {String? id,
          Value<String?> serverId = const Value.absent(),
          Value<String?> parentId = const Value.absent(),
          Value<String?> seriesId = const Value.absent(),
          String? name,
          String? type,
          Value<String?> overview = const Value.absent(),
          Value<double?> communityRating = const Value.absent(),
          Value<int?> productionYear = const Value.absent(),
          Value<int?> indexNumber = const Value.absent(),
          Value<int?> parentIndexNumber = const Value.absent(),
          Value<int?> runTimeTicks = const Value.absent(),
          Value<String?> imageTags = const Value.absent(),
          Value<String?> backdropImageTags = const Value.absent(),
          Value<String?> userData = const Value.absent(),
          Value<String?> mediaSources = const Value.absent(),
          Value<String?> providerIds = const Value.absent(),
          DateTime? lastSynced}) =>
      LocalItemData(
        id: id ?? this.id,
        serverId: serverId.present ? serverId.value : this.serverId,
        parentId: parentId.present ? parentId.value : this.parentId,
        seriesId: seriesId.present ? seriesId.value : this.seriesId,
        name: name ?? this.name,
        type: type ?? this.type,
        overview: overview.present ? overview.value : this.overview,
        communityRating: communityRating.present
            ? communityRating.value
            : this.communityRating,
        productionYear:
            productionYear.present ? productionYear.value : this.productionYear,
        indexNumber: indexNumber.present ? indexNumber.value : this.indexNumber,
        parentIndexNumber: parentIndexNumber.present
            ? parentIndexNumber.value
            : this.parentIndexNumber,
        runTimeTicks:
            runTimeTicks.present ? runTimeTicks.value : this.runTimeTicks,
        imageTags: imageTags.present ? imageTags.value : this.imageTags,
        backdropImageTags: backdropImageTags.present
            ? backdropImageTags.value
            : this.backdropImageTags,
        userData: userData.present ? userData.value : this.userData,
        mediaSources:
            mediaSources.present ? mediaSources.value : this.mediaSources,
        providerIds: providerIds.present ? providerIds.value : this.providerIds,
        lastSynced: lastSynced ?? this.lastSynced,
      );
  LocalItemData copyWithCompanion(LocalItemsCompanion data) {
    return LocalItemData(
      id: data.id.present ? data.id.value : this.id,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      seriesId: data.seriesId.present ? data.seriesId.value : this.seriesId,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      overview: data.overview.present ? data.overview.value : this.overview,
      communityRating: data.communityRating.present
          ? data.communityRating.value
          : this.communityRating,
      productionYear: data.productionYear.present
          ? data.productionYear.value
          : this.productionYear,
      indexNumber:
          data.indexNumber.present ? data.indexNumber.value : this.indexNumber,
      parentIndexNumber: data.parentIndexNumber.present
          ? data.parentIndexNumber.value
          : this.parentIndexNumber,
      runTimeTicks: data.runTimeTicks.present
          ? data.runTimeTicks.value
          : this.runTimeTicks,
      imageTags: data.imageTags.present ? data.imageTags.value : this.imageTags,
      backdropImageTags: data.backdropImageTags.present
          ? data.backdropImageTags.value
          : this.backdropImageTags,
      userData: data.userData.present ? data.userData.value : this.userData,
      mediaSources: data.mediaSources.present
          ? data.mediaSources.value
          : this.mediaSources,
      providerIds:
          data.providerIds.present ? data.providerIds.value : this.providerIds,
      lastSynced:
          data.lastSynced.present ? data.lastSynced.value : this.lastSynced,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalItemData(')
          ..write('id: $id, ')
          ..write('serverId: $serverId, ')
          ..write('parentId: $parentId, ')
          ..write('seriesId: $seriesId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('overview: $overview, ')
          ..write('communityRating: $communityRating, ')
          ..write('productionYear: $productionYear, ')
          ..write('indexNumber: $indexNumber, ')
          ..write('parentIndexNumber: $parentIndexNumber, ')
          ..write('runTimeTicks: $runTimeTicks, ')
          ..write('imageTags: $imageTags, ')
          ..write('backdropImageTags: $backdropImageTags, ')
          ..write('userData: $userData, ')
          ..write('mediaSources: $mediaSources, ')
          ..write('providerIds: $providerIds, ')
          ..write('lastSynced: $lastSynced')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      serverId,
      parentId,
      seriesId,
      name,
      type,
      overview,
      communityRating,
      productionYear,
      indexNumber,
      parentIndexNumber,
      runTimeTicks,
      imageTags,
      backdropImageTags,
      userData,
      mediaSources,
      providerIds,
      lastSynced);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalItemData &&
          other.id == this.id &&
          other.serverId == this.serverId &&
          other.parentId == this.parentId &&
          other.seriesId == this.seriesId &&
          other.name == this.name &&
          other.type == this.type &&
          other.overview == this.overview &&
          other.communityRating == this.communityRating &&
          other.productionYear == this.productionYear &&
          other.indexNumber == this.indexNumber &&
          other.parentIndexNumber == this.parentIndexNumber &&
          other.runTimeTicks == this.runTimeTicks &&
          other.imageTags == this.imageTags &&
          other.backdropImageTags == this.backdropImageTags &&
          other.userData == this.userData &&
          other.mediaSources == this.mediaSources &&
          other.providerIds == this.providerIds &&
          other.lastSynced == this.lastSynced);
}

class LocalItemsCompanion extends UpdateCompanion<LocalItemData> {
  final Value<String> id;
  final Value<String?> serverId;
  final Value<String?> parentId;
  final Value<String?> seriesId;
  final Value<String> name;
  final Value<String> type;
  final Value<String?> overview;
  final Value<double?> communityRating;
  final Value<int?> productionYear;
  final Value<int?> indexNumber;
  final Value<int?> parentIndexNumber;
  final Value<int?> runTimeTicks;
  final Value<String?> imageTags;
  final Value<String?> backdropImageTags;
  final Value<String?> userData;
  final Value<String?> mediaSources;
  final Value<String?> providerIds;
  final Value<DateTime> lastSynced;
  final Value<int> rowid;
  const LocalItemsCompanion({
    this.id = const Value.absent(),
    this.serverId = const Value.absent(),
    this.parentId = const Value.absent(),
    this.seriesId = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.overview = const Value.absent(),
    this.communityRating = const Value.absent(),
    this.productionYear = const Value.absent(),
    this.indexNumber = const Value.absent(),
    this.parentIndexNumber = const Value.absent(),
    this.runTimeTicks = const Value.absent(),
    this.imageTags = const Value.absent(),
    this.backdropImageTags = const Value.absent(),
    this.userData = const Value.absent(),
    this.mediaSources = const Value.absent(),
    this.providerIds = const Value.absent(),
    this.lastSynced = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalItemsCompanion.insert({
    required String id,
    this.serverId = const Value.absent(),
    this.parentId = const Value.absent(),
    this.seriesId = const Value.absent(),
    required String name,
    required String type,
    this.overview = const Value.absent(),
    this.communityRating = const Value.absent(),
    this.productionYear = const Value.absent(),
    this.indexNumber = const Value.absent(),
    this.parentIndexNumber = const Value.absent(),
    this.runTimeTicks = const Value.absent(),
    this.imageTags = const Value.absent(),
    this.backdropImageTags = const Value.absent(),
    this.userData = const Value.absent(),
    this.mediaSources = const Value.absent(),
    this.providerIds = const Value.absent(),
    this.lastSynced = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        type = Value(type);
  static Insertable<LocalItemData> custom({
    Expression<String>? id,
    Expression<String>? serverId,
    Expression<String>? parentId,
    Expression<String>? seriesId,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? overview,
    Expression<double>? communityRating,
    Expression<int>? productionYear,
    Expression<int>? indexNumber,
    Expression<int>? parentIndexNumber,
    Expression<int>? runTimeTicks,
    Expression<String>? imageTags,
    Expression<String>? backdropImageTags,
    Expression<String>? userData,
    Expression<String>? mediaSources,
    Expression<String>? providerIds,
    Expression<DateTime>? lastSynced,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (serverId != null) 'server_id': serverId,
      if (parentId != null) 'parent_id': parentId,
      if (seriesId != null) 'series_id': seriesId,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (overview != null) 'overview': overview,
      if (communityRating != null) 'community_rating': communityRating,
      if (productionYear != null) 'production_year': productionYear,
      if (indexNumber != null) 'index_number': indexNumber,
      if (parentIndexNumber != null) 'parent_index_number': parentIndexNumber,
      if (runTimeTicks != null) 'run_time_ticks': runTimeTicks,
      if (imageTags != null) 'image_tags': imageTags,
      if (backdropImageTags != null) 'backdrop_image_tags': backdropImageTags,
      if (userData != null) 'user_data': userData,
      if (mediaSources != null) 'media_sources': mediaSources,
      if (providerIds != null) 'provider_ids': providerIds,
      if (lastSynced != null) 'last_synced': lastSynced,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalItemsCompanion copyWith(
      {Value<String>? id,
      Value<String?>? serverId,
      Value<String?>? parentId,
      Value<String?>? seriesId,
      Value<String>? name,
      Value<String>? type,
      Value<String?>? overview,
      Value<double?>? communityRating,
      Value<int?>? productionYear,
      Value<int?>? indexNumber,
      Value<int?>? parentIndexNumber,
      Value<int?>? runTimeTicks,
      Value<String?>? imageTags,
      Value<String?>? backdropImageTags,
      Value<String?>? userData,
      Value<String?>? mediaSources,
      Value<String?>? providerIds,
      Value<DateTime>? lastSynced,
      Value<int>? rowid}) {
    return LocalItemsCompanion(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      parentId: parentId ?? this.parentId,
      seriesId: seriesId ?? this.seriesId,
      name: name ?? this.name,
      type: type ?? this.type,
      overview: overview ?? this.overview,
      communityRating: communityRating ?? this.communityRating,
      productionYear: productionYear ?? this.productionYear,
      indexNumber: indexNumber ?? this.indexNumber,
      parentIndexNumber: parentIndexNumber ?? this.parentIndexNumber,
      runTimeTicks: runTimeTicks ?? this.runTimeTicks,
      imageTags: imageTags ?? this.imageTags,
      backdropImageTags: backdropImageTags ?? this.backdropImageTags,
      userData: userData ?? this.userData,
      mediaSources: mediaSources ?? this.mediaSources,
      providerIds: providerIds ?? this.providerIds,
      lastSynced: lastSynced ?? this.lastSynced,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (seriesId.present) {
      map['series_id'] = Variable<String>(seriesId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (overview.present) {
      map['overview'] = Variable<String>(overview.value);
    }
    if (communityRating.present) {
      map['community_rating'] = Variable<double>(communityRating.value);
    }
    if (productionYear.present) {
      map['production_year'] = Variable<int>(productionYear.value);
    }
    if (indexNumber.present) {
      map['index_number'] = Variable<int>(indexNumber.value);
    }
    if (parentIndexNumber.present) {
      map['parent_index_number'] = Variable<int>(parentIndexNumber.value);
    }
    if (runTimeTicks.present) {
      map['run_time_ticks'] = Variable<int>(runTimeTicks.value);
    }
    if (imageTags.present) {
      map['image_tags'] = Variable<String>(imageTags.value);
    }
    if (backdropImageTags.present) {
      map['backdrop_image_tags'] = Variable<String>(backdropImageTags.value);
    }
    if (userData.present) {
      map['user_data'] = Variable<String>(userData.value);
    }
    if (mediaSources.present) {
      map['media_sources'] = Variable<String>(mediaSources.value);
    }
    if (providerIds.present) {
      map['provider_ids'] = Variable<String>(providerIds.value);
    }
    if (lastSynced.present) {
      map['last_synced'] = Variable<DateTime>(lastSynced.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalItemsCompanion(')
          ..write('id: $id, ')
          ..write('serverId: $serverId, ')
          ..write('parentId: $parentId, ')
          ..write('seriesId: $seriesId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('overview: $overview, ')
          ..write('communityRating: $communityRating, ')
          ..write('productionYear: $productionYear, ')
          ..write('indexNumber: $indexNumber, ')
          ..write('parentIndexNumber: $parentIndexNumber, ')
          ..write('runTimeTicks: $runTimeTicks, ')
          ..write('imageTags: $imageTags, ')
          ..write('backdropImageTags: $backdropImageTags, ')
          ..write('userData: $userData, ')
          ..write('mediaSources: $mediaSources, ')
          ..write('providerIds: $providerIds, ')
          ..write('lastSynced: $lastSynced, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ApiCachesTable apiCaches = $ApiCachesTable(this);
  late final $PlaybackHistoriesTable playbackHistories =
      $PlaybackHistoriesTable(this);
  late final $PlayerSettingsTable playerSettings = $PlayerSettingsTable(this);
  late final $CacheObjectsTable cacheObjects = $CacheObjectsTable(this);
  late final $LocalItemsTable localItems = $LocalItemsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [apiCaches, playbackHistories, playerSettings, cacheObjects, localItems];
}

typedef $$ApiCachesTableCreateCompanionBuilder = ApiCachesCompanion Function({
  required String cacheKey,
  required String dataJson,
  Value<String?> etag,
  required DateTime timestamp,
  Value<int> rowid,
});
typedef $$ApiCachesTableUpdateCompanionBuilder = ApiCachesCompanion Function({
  Value<String> cacheKey,
  Value<String> dataJson,
  Value<String?> etag,
  Value<DateTime> timestamp,
  Value<int> rowid,
});

class $$ApiCachesTableFilterComposer
    extends Composer<_$AppDatabase, $ApiCachesTable> {
  $$ApiCachesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cacheKey => $composableBuilder(
      column: $table.cacheKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dataJson => $composableBuilder(
      column: $table.dataJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get etag => $composableBuilder(
      column: $table.etag, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
      column: $table.timestamp, builder: (column) => ColumnFilters(column));
}

class $$ApiCachesTableOrderingComposer
    extends Composer<_$AppDatabase, $ApiCachesTable> {
  $$ApiCachesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cacheKey => $composableBuilder(
      column: $table.cacheKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dataJson => $composableBuilder(
      column: $table.dataJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get etag => $composableBuilder(
      column: $table.etag, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
      column: $table.timestamp, builder: (column) => ColumnOrderings(column));
}

class $$ApiCachesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ApiCachesTable> {
  $$ApiCachesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cacheKey =>
      $composableBuilder(column: $table.cacheKey, builder: (column) => column);

  GeneratedColumn<String> get dataJson =>
      $composableBuilder(column: $table.dataJson, builder: (column) => column);

  GeneratedColumn<String> get etag =>
      $composableBuilder(column: $table.etag, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);
}

class $$ApiCachesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ApiCachesTable,
    ApiCacheData,
    $$ApiCachesTableFilterComposer,
    $$ApiCachesTableOrderingComposer,
    $$ApiCachesTableAnnotationComposer,
    $$ApiCachesTableCreateCompanionBuilder,
    $$ApiCachesTableUpdateCompanionBuilder,
    (
      ApiCacheData,
      BaseReferences<_$AppDatabase, $ApiCachesTable, ApiCacheData>
    ),
    ApiCacheData,
    PrefetchHooks Function()> {
  $$ApiCachesTableTableManager(_$AppDatabase db, $ApiCachesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ApiCachesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ApiCachesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ApiCachesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> cacheKey = const Value.absent(),
            Value<String> dataJson = const Value.absent(),
            Value<String?> etag = const Value.absent(),
            Value<DateTime> timestamp = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ApiCachesCompanion(
            cacheKey: cacheKey,
            dataJson: dataJson,
            etag: etag,
            timestamp: timestamp,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String cacheKey,
            required String dataJson,
            Value<String?> etag = const Value.absent(),
            required DateTime timestamp,
            Value<int> rowid = const Value.absent(),
          }) =>
              ApiCachesCompanion.insert(
            cacheKey: cacheKey,
            dataJson: dataJson,
            etag: etag,
            timestamp: timestamp,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ApiCachesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ApiCachesTable,
    ApiCacheData,
    $$ApiCachesTableFilterComposer,
    $$ApiCachesTableOrderingComposer,
    $$ApiCachesTableAnnotationComposer,
    $$ApiCachesTableCreateCompanionBuilder,
    $$ApiCachesTableUpdateCompanionBuilder,
    (
      ApiCacheData,
      BaseReferences<_$AppDatabase, $ApiCachesTable, ApiCacheData>
    ),
    ApiCacheData,
    PrefetchHooks Function()>;
typedef $$PlaybackHistoriesTableCreateCompanionBuilder
    = PlaybackHistoriesCompanion Function({
  required String itemId,
  Value<String?> name,
  Value<String?> type,
  Value<String?> primaryImageTag,
  Value<String?> backdropImageTag,
  Value<String?> seriesName,
  Value<String?> seriesId,
  Value<int?> seasonNumber,
  Value<int?> episodeNumber,
  Value<int> positionMs,
  required DateTime lastPlayed,
  Value<bool> isFinished,
  Value<bool> isSynced,
  Value<int> rowid,
});
typedef $$PlaybackHistoriesTableUpdateCompanionBuilder
    = PlaybackHistoriesCompanion Function({
  Value<String> itemId,
  Value<String?> name,
  Value<String?> type,
  Value<String?> primaryImageTag,
  Value<String?> backdropImageTag,
  Value<String?> seriesName,
  Value<String?> seriesId,
  Value<int?> seasonNumber,
  Value<int?> episodeNumber,
  Value<int> positionMs,
  Value<DateTime> lastPlayed,
  Value<bool> isFinished,
  Value<bool> isSynced,
  Value<int> rowid,
});

class $$PlaybackHistoriesTableFilterComposer
    extends Composer<_$AppDatabase, $PlaybackHistoriesTable> {
  $$PlaybackHistoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemId => $composableBuilder(
      column: $table.itemId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get primaryImageTag => $composableBuilder(
      column: $table.primaryImageTag,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get backdropImageTag => $composableBuilder(
      column: $table.backdropImageTag,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get seriesName => $composableBuilder(
      column: $table.seriesName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get seriesId => $composableBuilder(
      column: $table.seriesId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get seasonNumber => $composableBuilder(
      column: $table.seasonNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get episodeNumber => $composableBuilder(
      column: $table.episodeNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get positionMs => $composableBuilder(
      column: $table.positionMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastPlayed => $composableBuilder(
      column: $table.lastPlayed, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isFinished => $composableBuilder(
      column: $table.isFinished, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isSynced => $composableBuilder(
      column: $table.isSynced, builder: (column) => ColumnFilters(column));
}

class $$PlaybackHistoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaybackHistoriesTable> {
  $$PlaybackHistoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemId => $composableBuilder(
      column: $table.itemId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get primaryImageTag => $composableBuilder(
      column: $table.primaryImageTag,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get backdropImageTag => $composableBuilder(
      column: $table.backdropImageTag,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get seriesName => $composableBuilder(
      column: $table.seriesName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get seriesId => $composableBuilder(
      column: $table.seriesId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get seasonNumber => $composableBuilder(
      column: $table.seasonNumber,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get episodeNumber => $composableBuilder(
      column: $table.episodeNumber,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get positionMs => $composableBuilder(
      column: $table.positionMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastPlayed => $composableBuilder(
      column: $table.lastPlayed, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isFinished => $composableBuilder(
      column: $table.isFinished, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isSynced => $composableBuilder(
      column: $table.isSynced, builder: (column) => ColumnOrderings(column));
}

class $$PlaybackHistoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaybackHistoriesTable> {
  $$PlaybackHistoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get primaryImageTag => $composableBuilder(
      column: $table.primaryImageTag, builder: (column) => column);

  GeneratedColumn<String> get backdropImageTag => $composableBuilder(
      column: $table.backdropImageTag, builder: (column) => column);

  GeneratedColumn<String> get seriesName => $composableBuilder(
      column: $table.seriesName, builder: (column) => column);

  GeneratedColumn<String> get seriesId =>
      $composableBuilder(column: $table.seriesId, builder: (column) => column);

  GeneratedColumn<int> get seasonNumber => $composableBuilder(
      column: $table.seasonNumber, builder: (column) => column);

  GeneratedColumn<int> get episodeNumber => $composableBuilder(
      column: $table.episodeNumber, builder: (column) => column);

  GeneratedColumn<int> get positionMs => $composableBuilder(
      column: $table.positionMs, builder: (column) => column);

  GeneratedColumn<DateTime> get lastPlayed => $composableBuilder(
      column: $table.lastPlayed, builder: (column) => column);

  GeneratedColumn<bool> get isFinished => $composableBuilder(
      column: $table.isFinished, builder: (column) => column);

  GeneratedColumn<bool> get isSynced =>
      $composableBuilder(column: $table.isSynced, builder: (column) => column);
}

class $$PlaybackHistoriesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PlaybackHistoriesTable,
    PlaybackHistoryData,
    $$PlaybackHistoriesTableFilterComposer,
    $$PlaybackHistoriesTableOrderingComposer,
    $$PlaybackHistoriesTableAnnotationComposer,
    $$PlaybackHistoriesTableCreateCompanionBuilder,
    $$PlaybackHistoriesTableUpdateCompanionBuilder,
    (
      PlaybackHistoryData,
      BaseReferences<_$AppDatabase, $PlaybackHistoriesTable,
          PlaybackHistoryData>
    ),
    PlaybackHistoryData,
    PrefetchHooks Function()> {
  $$PlaybackHistoriesTableTableManager(
      _$AppDatabase db, $PlaybackHistoriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaybackHistoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaybackHistoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaybackHistoriesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> itemId = const Value.absent(),
            Value<String?> name = const Value.absent(),
            Value<String?> type = const Value.absent(),
            Value<String?> primaryImageTag = const Value.absent(),
            Value<String?> backdropImageTag = const Value.absent(),
            Value<String?> seriesName = const Value.absent(),
            Value<String?> seriesId = const Value.absent(),
            Value<int?> seasonNumber = const Value.absent(),
            Value<int?> episodeNumber = const Value.absent(),
            Value<int> positionMs = const Value.absent(),
            Value<DateTime> lastPlayed = const Value.absent(),
            Value<bool> isFinished = const Value.absent(),
            Value<bool> isSynced = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PlaybackHistoriesCompanion(
            itemId: itemId,
            name: name,
            type: type,
            primaryImageTag: primaryImageTag,
            backdropImageTag: backdropImageTag,
            seriesName: seriesName,
            seriesId: seriesId,
            seasonNumber: seasonNumber,
            episodeNumber: episodeNumber,
            positionMs: positionMs,
            lastPlayed: lastPlayed,
            isFinished: isFinished,
            isSynced: isSynced,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String itemId,
            Value<String?> name = const Value.absent(),
            Value<String?> type = const Value.absent(),
            Value<String?> primaryImageTag = const Value.absent(),
            Value<String?> backdropImageTag = const Value.absent(),
            Value<String?> seriesName = const Value.absent(),
            Value<String?> seriesId = const Value.absent(),
            Value<int?> seasonNumber = const Value.absent(),
            Value<int?> episodeNumber = const Value.absent(),
            Value<int> positionMs = const Value.absent(),
            required DateTime lastPlayed,
            Value<bool> isFinished = const Value.absent(),
            Value<bool> isSynced = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PlaybackHistoriesCompanion.insert(
            itemId: itemId,
            name: name,
            type: type,
            primaryImageTag: primaryImageTag,
            backdropImageTag: backdropImageTag,
            seriesName: seriesName,
            seriesId: seriesId,
            seasonNumber: seasonNumber,
            episodeNumber: episodeNumber,
            positionMs: positionMs,
            lastPlayed: lastPlayed,
            isFinished: isFinished,
            isSynced: isSynced,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$PlaybackHistoriesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PlaybackHistoriesTable,
    PlaybackHistoryData,
    $$PlaybackHistoriesTableFilterComposer,
    $$PlaybackHistoriesTableOrderingComposer,
    $$PlaybackHistoriesTableAnnotationComposer,
    $$PlaybackHistoriesTableCreateCompanionBuilder,
    $$PlaybackHistoriesTableUpdateCompanionBuilder,
    (
      PlaybackHistoryData,
      BaseReferences<_$AppDatabase, $PlaybackHistoriesTable,
          PlaybackHistoryData>
    ),
    PlaybackHistoryData,
    PrefetchHooks Function()>;
typedef $$PlayerSettingsTableCreateCompanionBuilder = PlayerSettingsCompanion
    Function({
  required String settingKey,
  required String settingValue,
  Value<int> rowid,
});
typedef $$PlayerSettingsTableUpdateCompanionBuilder = PlayerSettingsCompanion
    Function({
  Value<String> settingKey,
  Value<String> settingValue,
  Value<int> rowid,
});

class $$PlayerSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $PlayerSettingsTable> {
  $$PlayerSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get settingKey => $composableBuilder(
      column: $table.settingKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get settingValue => $composableBuilder(
      column: $table.settingValue, builder: (column) => ColumnFilters(column));
}

class $$PlayerSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlayerSettingsTable> {
  $$PlayerSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get settingKey => $composableBuilder(
      column: $table.settingKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get settingValue => $composableBuilder(
      column: $table.settingValue,
      builder: (column) => ColumnOrderings(column));
}

class $$PlayerSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlayerSettingsTable> {
  $$PlayerSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get settingKey => $composableBuilder(
      column: $table.settingKey, builder: (column) => column);

  GeneratedColumn<String> get settingValue => $composableBuilder(
      column: $table.settingValue, builder: (column) => column);
}

class $$PlayerSettingsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PlayerSettingsTable,
    PlayerSetting,
    $$PlayerSettingsTableFilterComposer,
    $$PlayerSettingsTableOrderingComposer,
    $$PlayerSettingsTableAnnotationComposer,
    $$PlayerSettingsTableCreateCompanionBuilder,
    $$PlayerSettingsTableUpdateCompanionBuilder,
    (
      PlayerSetting,
      BaseReferences<_$AppDatabase, $PlayerSettingsTable, PlayerSetting>
    ),
    PlayerSetting,
    PrefetchHooks Function()> {
  $$PlayerSettingsTableTableManager(
      _$AppDatabase db, $PlayerSettingsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlayerSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlayerSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlayerSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> settingKey = const Value.absent(),
            Value<String> settingValue = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PlayerSettingsCompanion(
            settingKey: settingKey,
            settingValue: settingValue,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String settingKey,
            required String settingValue,
            Value<int> rowid = const Value.absent(),
          }) =>
              PlayerSettingsCompanion.insert(
            settingKey: settingKey,
            settingValue: settingValue,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$PlayerSettingsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PlayerSettingsTable,
    PlayerSetting,
    $$PlayerSettingsTableFilterComposer,
    $$PlayerSettingsTableOrderingComposer,
    $$PlayerSettingsTableAnnotationComposer,
    $$PlayerSettingsTableCreateCompanionBuilder,
    $$PlayerSettingsTableUpdateCompanionBuilder,
    (
      PlayerSetting,
      BaseReferences<_$AppDatabase, $PlayerSettingsTable, PlayerSetting>
    ),
    PlayerSetting,
    PrefetchHooks Function()>;
typedef $$CacheObjectsTableCreateCompanionBuilder = CacheObjectsCompanion
    Function({
  Value<int> id,
  required String url,
  required String key,
  Value<String?> eTag,
  Value<DateTime?> validTill,
  Value<DateTime?> touched,
  Value<int?> length,
  Value<String?> relativePath,
});
typedef $$CacheObjectsTableUpdateCompanionBuilder = CacheObjectsCompanion
    Function({
  Value<int> id,
  Value<String> url,
  Value<String> key,
  Value<String?> eTag,
  Value<DateTime?> validTill,
  Value<DateTime?> touched,
  Value<int?> length,
  Value<String?> relativePath,
});

class $$CacheObjectsTableFilterComposer
    extends Composer<_$AppDatabase, $CacheObjectsTable> {
  $$CacheObjectsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get url => $composableBuilder(
      column: $table.url, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get eTag => $composableBuilder(
      column: $table.eTag, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get validTill => $composableBuilder(
      column: $table.validTill, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get touched => $composableBuilder(
      column: $table.touched, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get length => $composableBuilder(
      column: $table.length, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get relativePath => $composableBuilder(
      column: $table.relativePath, builder: (column) => ColumnFilters(column));
}

class $$CacheObjectsTableOrderingComposer
    extends Composer<_$AppDatabase, $CacheObjectsTable> {
  $$CacheObjectsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get url => $composableBuilder(
      column: $table.url, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get eTag => $composableBuilder(
      column: $table.eTag, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get validTill => $composableBuilder(
      column: $table.validTill, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get touched => $composableBuilder(
      column: $table.touched, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get length => $composableBuilder(
      column: $table.length, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get relativePath => $composableBuilder(
      column: $table.relativePath,
      builder: (column) => ColumnOrderings(column));
}

class $$CacheObjectsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CacheObjectsTable> {
  $$CacheObjectsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get eTag =>
      $composableBuilder(column: $table.eTag, builder: (column) => column);

  GeneratedColumn<DateTime> get validTill =>
      $composableBuilder(column: $table.validTill, builder: (column) => column);

  GeneratedColumn<DateTime> get touched =>
      $composableBuilder(column: $table.touched, builder: (column) => column);

  GeneratedColumn<int> get length =>
      $composableBuilder(column: $table.length, builder: (column) => column);

  GeneratedColumn<String> get relativePath => $composableBuilder(
      column: $table.relativePath, builder: (column) => column);
}

class $$CacheObjectsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CacheObjectsTable,
    CacheObjectData,
    $$CacheObjectsTableFilterComposer,
    $$CacheObjectsTableOrderingComposer,
    $$CacheObjectsTableAnnotationComposer,
    $$CacheObjectsTableCreateCompanionBuilder,
    $$CacheObjectsTableUpdateCompanionBuilder,
    (
      CacheObjectData,
      BaseReferences<_$AppDatabase, $CacheObjectsTable, CacheObjectData>
    ),
    CacheObjectData,
    PrefetchHooks Function()> {
  $$CacheObjectsTableTableManager(_$AppDatabase db, $CacheObjectsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CacheObjectsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CacheObjectsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CacheObjectsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> url = const Value.absent(),
            Value<String> key = const Value.absent(),
            Value<String?> eTag = const Value.absent(),
            Value<DateTime?> validTill = const Value.absent(),
            Value<DateTime?> touched = const Value.absent(),
            Value<int?> length = const Value.absent(),
            Value<String?> relativePath = const Value.absent(),
          }) =>
              CacheObjectsCompanion(
            id: id,
            url: url,
            key: key,
            eTag: eTag,
            validTill: validTill,
            touched: touched,
            length: length,
            relativePath: relativePath,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String url,
            required String key,
            Value<String?> eTag = const Value.absent(),
            Value<DateTime?> validTill = const Value.absent(),
            Value<DateTime?> touched = const Value.absent(),
            Value<int?> length = const Value.absent(),
            Value<String?> relativePath = const Value.absent(),
          }) =>
              CacheObjectsCompanion.insert(
            id: id,
            url: url,
            key: key,
            eTag: eTag,
            validTill: validTill,
            touched: touched,
            length: length,
            relativePath: relativePath,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CacheObjectsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CacheObjectsTable,
    CacheObjectData,
    $$CacheObjectsTableFilterComposer,
    $$CacheObjectsTableOrderingComposer,
    $$CacheObjectsTableAnnotationComposer,
    $$CacheObjectsTableCreateCompanionBuilder,
    $$CacheObjectsTableUpdateCompanionBuilder,
    (
      CacheObjectData,
      BaseReferences<_$AppDatabase, $CacheObjectsTable, CacheObjectData>
    ),
    CacheObjectData,
    PrefetchHooks Function()>;
typedef $$LocalItemsTableCreateCompanionBuilder = LocalItemsCompanion Function({
  required String id,
  Value<String?> serverId,
  Value<String?> parentId,
  Value<String?> seriesId,
  required String name,
  required String type,
  Value<String?> overview,
  Value<double?> communityRating,
  Value<int?> productionYear,
  Value<int?> indexNumber,
  Value<int?> parentIndexNumber,
  Value<int?> runTimeTicks,
  Value<String?> imageTags,
  Value<String?> backdropImageTags,
  Value<String?> userData,
  Value<String?> mediaSources,
  Value<String?> providerIds,
  Value<DateTime> lastSynced,
  Value<int> rowid,
});
typedef $$LocalItemsTableUpdateCompanionBuilder = LocalItemsCompanion Function({
  Value<String> id,
  Value<String?> serverId,
  Value<String?> parentId,
  Value<String?> seriesId,
  Value<String> name,
  Value<String> type,
  Value<String?> overview,
  Value<double?> communityRating,
  Value<int?> productionYear,
  Value<int?> indexNumber,
  Value<int?> parentIndexNumber,
  Value<int?> runTimeTicks,
  Value<String?> imageTags,
  Value<String?> backdropImageTags,
  Value<String?> userData,
  Value<String?> mediaSources,
  Value<String?> providerIds,
  Value<DateTime> lastSynced,
  Value<int> rowid,
});

class $$LocalItemsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalItemsTable> {
  $$LocalItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serverId => $composableBuilder(
      column: $table.serverId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get parentId => $composableBuilder(
      column: $table.parentId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get seriesId => $composableBuilder(
      column: $table.seriesId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get overview => $composableBuilder(
      column: $table.overview, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get communityRating => $composableBuilder(
      column: $table.communityRating,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get productionYear => $composableBuilder(
      column: $table.productionYear,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get indexNumber => $composableBuilder(
      column: $table.indexNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get parentIndexNumber => $composableBuilder(
      column: $table.parentIndexNumber,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get runTimeTicks => $composableBuilder(
      column: $table.runTimeTicks, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get imageTags => $composableBuilder(
      column: $table.imageTags, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get backdropImageTags => $composableBuilder(
      column: $table.backdropImageTags,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get userData => $composableBuilder(
      column: $table.userData, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mediaSources => $composableBuilder(
      column: $table.mediaSources, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get providerIds => $composableBuilder(
      column: $table.providerIds, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastSynced => $composableBuilder(
      column: $table.lastSynced, builder: (column) => ColumnFilters(column));
}

class $$LocalItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalItemsTable> {
  $$LocalItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serverId => $composableBuilder(
      column: $table.serverId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get parentId => $composableBuilder(
      column: $table.parentId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get seriesId => $composableBuilder(
      column: $table.seriesId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get overview => $composableBuilder(
      column: $table.overview, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get communityRating => $composableBuilder(
      column: $table.communityRating,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get productionYear => $composableBuilder(
      column: $table.productionYear,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get indexNumber => $composableBuilder(
      column: $table.indexNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get parentIndexNumber => $composableBuilder(
      column: $table.parentIndexNumber,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get runTimeTicks => $composableBuilder(
      column: $table.runTimeTicks,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get imageTags => $composableBuilder(
      column: $table.imageTags, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get backdropImageTags => $composableBuilder(
      column: $table.backdropImageTags,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get userData => $composableBuilder(
      column: $table.userData, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mediaSources => $composableBuilder(
      column: $table.mediaSources,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get providerIds => $composableBuilder(
      column: $table.providerIds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastSynced => $composableBuilder(
      column: $table.lastSynced, builder: (column) => ColumnOrderings(column));
}

class $$LocalItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalItemsTable> {
  $$LocalItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get seriesId =>
      $composableBuilder(column: $table.seriesId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get overview =>
      $composableBuilder(column: $table.overview, builder: (column) => column);

  GeneratedColumn<double> get communityRating => $composableBuilder(
      column: $table.communityRating, builder: (column) => column);

  GeneratedColumn<int> get productionYear => $composableBuilder(
      column: $table.productionYear, builder: (column) => column);

  GeneratedColumn<int> get indexNumber => $composableBuilder(
      column: $table.indexNumber, builder: (column) => column);

  GeneratedColumn<int> get parentIndexNumber => $composableBuilder(
      column: $table.parentIndexNumber, builder: (column) => column);

  GeneratedColumn<int> get runTimeTicks => $composableBuilder(
      column: $table.runTimeTicks, builder: (column) => column);

  GeneratedColumn<String> get imageTags =>
      $composableBuilder(column: $table.imageTags, builder: (column) => column);

  GeneratedColumn<String> get backdropImageTags => $composableBuilder(
      column: $table.backdropImageTags, builder: (column) => column);

  GeneratedColumn<String> get userData =>
      $composableBuilder(column: $table.userData, builder: (column) => column);

  GeneratedColumn<String> get mediaSources => $composableBuilder(
      column: $table.mediaSources, builder: (column) => column);

  GeneratedColumn<String> get providerIds => $composableBuilder(
      column: $table.providerIds, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSynced => $composableBuilder(
      column: $table.lastSynced, builder: (column) => column);
}

class $$LocalItemsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $LocalItemsTable,
    LocalItemData,
    $$LocalItemsTableFilterComposer,
    $$LocalItemsTableOrderingComposer,
    $$LocalItemsTableAnnotationComposer,
    $$LocalItemsTableCreateCompanionBuilder,
    $$LocalItemsTableUpdateCompanionBuilder,
    (
      LocalItemData,
      BaseReferences<_$AppDatabase, $LocalItemsTable, LocalItemData>
    ),
    LocalItemData,
    PrefetchHooks Function()> {
  $$LocalItemsTableTableManager(_$AppDatabase db, $LocalItemsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String?> serverId = const Value.absent(),
            Value<String?> parentId = const Value.absent(),
            Value<String?> seriesId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<String?> overview = const Value.absent(),
            Value<double?> communityRating = const Value.absent(),
            Value<int?> productionYear = const Value.absent(),
            Value<int?> indexNumber = const Value.absent(),
            Value<int?> parentIndexNumber = const Value.absent(),
            Value<int?> runTimeTicks = const Value.absent(),
            Value<String?> imageTags = const Value.absent(),
            Value<String?> backdropImageTags = const Value.absent(),
            Value<String?> userData = const Value.absent(),
            Value<String?> mediaSources = const Value.absent(),
            Value<String?> providerIds = const Value.absent(),
            Value<DateTime> lastSynced = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalItemsCompanion(
            id: id,
            serverId: serverId,
            parentId: parentId,
            seriesId: seriesId,
            name: name,
            type: type,
            overview: overview,
            communityRating: communityRating,
            productionYear: productionYear,
            indexNumber: indexNumber,
            parentIndexNumber: parentIndexNumber,
            runTimeTicks: runTimeTicks,
            imageTags: imageTags,
            backdropImageTags: backdropImageTags,
            userData: userData,
            mediaSources: mediaSources,
            providerIds: providerIds,
            lastSynced: lastSynced,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            Value<String?> serverId = const Value.absent(),
            Value<String?> parentId = const Value.absent(),
            Value<String?> seriesId = const Value.absent(),
            required String name,
            required String type,
            Value<String?> overview = const Value.absent(),
            Value<double?> communityRating = const Value.absent(),
            Value<int?> productionYear = const Value.absent(),
            Value<int?> indexNumber = const Value.absent(),
            Value<int?> parentIndexNumber = const Value.absent(),
            Value<int?> runTimeTicks = const Value.absent(),
            Value<String?> imageTags = const Value.absent(),
            Value<String?> backdropImageTags = const Value.absent(),
            Value<String?> userData = const Value.absent(),
            Value<String?> mediaSources = const Value.absent(),
            Value<String?> providerIds = const Value.absent(),
            Value<DateTime> lastSynced = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalItemsCompanion.insert(
            id: id,
            serverId: serverId,
            parentId: parentId,
            seriesId: seriesId,
            name: name,
            type: type,
            overview: overview,
            communityRating: communityRating,
            productionYear: productionYear,
            indexNumber: indexNumber,
            parentIndexNumber: parentIndexNumber,
            runTimeTicks: runTimeTicks,
            imageTags: imageTags,
            backdropImageTags: backdropImageTags,
            userData: userData,
            mediaSources: mediaSources,
            providerIds: providerIds,
            lastSynced: lastSynced,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalItemsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $LocalItemsTable,
    LocalItemData,
    $$LocalItemsTableFilterComposer,
    $$LocalItemsTableOrderingComposer,
    $$LocalItemsTableAnnotationComposer,
    $$LocalItemsTableCreateCompanionBuilder,
    $$LocalItemsTableUpdateCompanionBuilder,
    (
      LocalItemData,
      BaseReferences<_$AppDatabase, $LocalItemsTable, LocalItemData>
    ),
    LocalItemData,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ApiCachesTableTableManager get apiCaches =>
      $$ApiCachesTableTableManager(_db, _db.apiCaches);
  $$PlaybackHistoriesTableTableManager get playbackHistories =>
      $$PlaybackHistoriesTableTableManager(_db, _db.playbackHistories);
  $$PlayerSettingsTableTableManager get playerSettings =>
      $$PlayerSettingsTableTableManager(_db, _db.playerSettings);
  $$CacheObjectsTableTableManager get cacheObjects =>
      $$CacheObjectsTableTableManager(_db, _db.cacheObjects);
  $$LocalItemsTableTableManager get localItems =>
      $$LocalItemsTableTableManager(_db, _db.localItems);
}
