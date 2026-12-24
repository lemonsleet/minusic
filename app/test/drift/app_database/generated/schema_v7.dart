// dart format width=80
// GENERATED CODE, DO NOT EDIT BY HAND.
// ignore_for_file: type=lint
import 'package:drift/drift.dart';

class SettingsEntries extends Table
    with TableInfo<SettingsEntries, SettingsEntriesData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SettingsEntries(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<int> schemaVersion = GeneratedColumn<int>(
    'schema_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const CustomExpression('1'),
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, schemaVersion];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings_entries';
  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingsEntriesData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingsEntriesData(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      schemaVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}schema_version'],
      )!,
    );
  }

  @override
  SettingsEntries createAlias(String alias) {
    return SettingsEntries(attachedDatabase, alias);
  }
}

class SettingsEntriesData extends DataClass
    implements Insertable<SettingsEntriesData> {
  final String key;
  final String value;
  final int schemaVersion;
  const SettingsEntriesData({
    required this.key,
    required this.value,
    required this.schemaVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['schema_version'] = Variable<int>(schemaVersion);
    return map;
  }

  SettingsEntriesCompanion toCompanion(bool nullToAbsent) {
    return SettingsEntriesCompanion(
      key: Value(key),
      value: Value(value),
      schemaVersion: Value(schemaVersion),
    );
  }

  factory SettingsEntriesData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingsEntriesData(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      schemaVersion: serializer.fromJson<int>(json['schemaVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'schemaVersion': serializer.toJson<int>(schemaVersion),
    };
  }

  SettingsEntriesData copyWith({
    String? key,
    String? value,
    int? schemaVersion,
  }) => SettingsEntriesData(
    key: key ?? this.key,
    value: value ?? this.value,
    schemaVersion: schemaVersion ?? this.schemaVersion,
  );
  SettingsEntriesData copyWithCompanion(SettingsEntriesCompanion data) {
    return SettingsEntriesData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      schemaVersion: data.schemaVersion.present
          ? data.schemaVersion.value
          : this.schemaVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingsEntriesData(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('schemaVersion: $schemaVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, schemaVersion);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingsEntriesData &&
          other.key == this.key &&
          other.value == this.value &&
          other.schemaVersion == this.schemaVersion);
}

class SettingsEntriesCompanion extends UpdateCompanion<SettingsEntriesData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> schemaVersion;
  final Value<int> rowid;
  const SettingsEntriesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsEntriesCompanion.insert({
    required String key,
    required String value,
    this.schemaVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingsEntriesData> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? schemaVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (schemaVersion != null) 'schema_version': schemaVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsEntriesCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? schemaVersion,
    Value<int>? rowid,
  }) {
    return SettingsEntriesCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (schemaVersion.present) {
      map['schema_version'] = Variable<int>(schemaVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsEntriesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Sources extends Table with TableInfo<Sources, SourcesData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Sources(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> uri = GeneratedColumn<String>(
    'uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<int> grantedAt = GeneratedColumn<int>(
    'granted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  late final GeneratedColumn<int> lastSeenAt = GeneratedColumn<int>(
    'last_seen_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const CustomExpression('\'online\''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    uri,
    displayName,
    grantedAt,
    lastSeenAt,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sources';
  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SourcesData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SourcesData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      uri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uri'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      grantedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}granted_at'],
      ),
      lastSeenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_seen_at'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
    );
  }

  @override
  Sources createAlias(String alias) {
    return Sources(attachedDatabase, alias);
  }
}

class SourcesData extends DataClass implements Insertable<SourcesData> {
  final String id;
  final String type;
  final String uri;
  final String displayName;
  final int? grantedAt;
  final int lastSeenAt;
  final String status;
  const SourcesData({
    required this.id,
    required this.type,
    required this.uri,
    required this.displayName,
    this.grantedAt,
    required this.lastSeenAt,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['type'] = Variable<String>(type);
    map['uri'] = Variable<String>(uri);
    map['display_name'] = Variable<String>(displayName);
    if (!nullToAbsent || grantedAt != null) {
      map['granted_at'] = Variable<int>(grantedAt);
    }
    map['last_seen_at'] = Variable<int>(lastSeenAt);
    map['status'] = Variable<String>(status);
    return map;
  }

  SourcesCompanion toCompanion(bool nullToAbsent) {
    return SourcesCompanion(
      id: Value(id),
      type: Value(type),
      uri: Value(uri),
      displayName: Value(displayName),
      grantedAt: grantedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(grantedAt),
      lastSeenAt: Value(lastSeenAt),
      status: Value(status),
    );
  }

  factory SourcesData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SourcesData(
      id: serializer.fromJson<String>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      uri: serializer.fromJson<String>(json['uri']),
      displayName: serializer.fromJson<String>(json['displayName']),
      grantedAt: serializer.fromJson<int?>(json['grantedAt']),
      lastSeenAt: serializer.fromJson<int>(json['lastSeenAt']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(type),
      'uri': serializer.toJson<String>(uri),
      'displayName': serializer.toJson<String>(displayName),
      'grantedAt': serializer.toJson<int?>(grantedAt),
      'lastSeenAt': serializer.toJson<int>(lastSeenAt),
      'status': serializer.toJson<String>(status),
    };
  }

  SourcesData copyWith({
    String? id,
    String? type,
    String? uri,
    String? displayName,
    Value<int?> grantedAt = const Value.absent(),
    int? lastSeenAt,
    String? status,
  }) => SourcesData(
    id: id ?? this.id,
    type: type ?? this.type,
    uri: uri ?? this.uri,
    displayName: displayName ?? this.displayName,
    grantedAt: grantedAt.present ? grantedAt.value : this.grantedAt,
    lastSeenAt: lastSeenAt ?? this.lastSeenAt,
    status: status ?? this.status,
  );
  SourcesData copyWithCompanion(SourcesCompanion data) {
    return SourcesData(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      uri: data.uri.present ? data.uri.value : this.uri,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      grantedAt: data.grantedAt.present ? data.grantedAt.value : this.grantedAt,
      lastSeenAt: data.lastSeenAt.present
          ? data.lastSeenAt.value
          : this.lastSeenAt,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SourcesData(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('uri: $uri, ')
          ..write('displayName: $displayName, ')
          ..write('grantedAt: $grantedAt, ')
          ..write('lastSeenAt: $lastSeenAt, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, type, uri, displayName, grantedAt, lastSeenAt, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SourcesData &&
          other.id == this.id &&
          other.type == this.type &&
          other.uri == this.uri &&
          other.displayName == this.displayName &&
          other.grantedAt == this.grantedAt &&
          other.lastSeenAt == this.lastSeenAt &&
          other.status == this.status);
}

class SourcesCompanion extends UpdateCompanion<SourcesData> {
  final Value<String> id;
  final Value<String> type;
  final Value<String> uri;
  final Value<String> displayName;
  final Value<int?> grantedAt;
  final Value<int> lastSeenAt;
  final Value<String> status;
  final Value<int> rowid;
  const SourcesCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.uri = const Value.absent(),
    this.displayName = const Value.absent(),
    this.grantedAt = const Value.absent(),
    this.lastSeenAt = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SourcesCompanion.insert({
    required String id,
    required String type,
    required String uri,
    required String displayName,
    this.grantedAt = const Value.absent(),
    required int lastSeenAt,
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       uri = Value(uri),
       displayName = Value(displayName),
       lastSeenAt = Value(lastSeenAt);
  static Insertable<SourcesData> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<String>? uri,
    Expression<String>? displayName,
    Expression<int>? grantedAt,
    Expression<int>? lastSeenAt,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (uri != null) 'uri': uri,
      if (displayName != null) 'display_name': displayName,
      if (grantedAt != null) 'granted_at': grantedAt,
      if (lastSeenAt != null) 'last_seen_at': lastSeenAt,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SourcesCompanion copyWith({
    Value<String>? id,
    Value<String>? type,
    Value<String>? uri,
    Value<String>? displayName,
    Value<int?>? grantedAt,
    Value<int>? lastSeenAt,
    Value<String>? status,
    Value<int>? rowid,
  }) {
    return SourcesCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      uri: uri ?? this.uri,
      displayName: displayName ?? this.displayName,
      grantedAt: grantedAt ?? this.grantedAt,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      status: status ?? this.status,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (uri.present) {
      map['uri'] = Variable<String>(uri.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (grantedAt.present) {
      map['granted_at'] = Variable<int>(grantedAt.value);
    }
    if (lastSeenAt.present) {
      map['last_seen_at'] = Variable<int>(lastSeenAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SourcesCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('uri: $uri, ')
          ..write('displayName: $displayName, ')
          ..write('grantedAt: $grantedAt, ')
          ..write('lastSeenAt: $lastSeenAt, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class AudioFiles extends Table with TableInfo<AudioFiles, AudioFilesData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  AudioFiles(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sources (id)',
    ),
  );
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> uri = GeneratedColumn<String>(
    'uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> relativePath = GeneratedColumn<String>(
    'relative_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  late final GeneratedColumn<int> mtimeMs = GeneratedColumn<int>(
    'mtime_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  late final GeneratedColumn<String> identityKey = GeneratedColumn<String>(
    'identity_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> availability = GeneratedColumn<String>(
    'availability',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const CustomExpression('\'available\''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourceId,
    externalId,
    uri,
    relativePath,
    sizeBytes,
    mtimeMs,
    contentHash,
    identityKey,
    availability,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audio_files';
  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {sourceId, externalId},
  ];
  @override
  AudioFilesData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AudioFilesData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      )!,
      uri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uri'],
      )!,
      relativePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relative_path'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      ),
      mtimeMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mtime_ms'],
      ),
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      ),
      identityKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}identity_key'],
      )!,
      availability: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}availability'],
      )!,
    );
  }

  @override
  AudioFiles createAlias(String alias) {
    return AudioFiles(attachedDatabase, alias);
  }
}

class AudioFilesData extends DataClass implements Insertable<AudioFilesData> {
  final String id;
  final String sourceId;
  final String externalId;
  final String uri;
  final String relativePath;
  final int? sizeBytes;
  final int? mtimeMs;
  final String? contentHash;
  final String identityKey;
  final String availability;
  const AudioFilesData({
    required this.id,
    required this.sourceId,
    required this.externalId,
    required this.uri,
    required this.relativePath,
    this.sizeBytes,
    this.mtimeMs,
    this.contentHash,
    required this.identityKey,
    required this.availability,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['source_id'] = Variable<String>(sourceId);
    map['external_id'] = Variable<String>(externalId);
    map['uri'] = Variable<String>(uri);
    map['relative_path'] = Variable<String>(relativePath);
    if (!nullToAbsent || sizeBytes != null) {
      map['size_bytes'] = Variable<int>(sizeBytes);
    }
    if (!nullToAbsent || mtimeMs != null) {
      map['mtime_ms'] = Variable<int>(mtimeMs);
    }
    if (!nullToAbsent || contentHash != null) {
      map['content_hash'] = Variable<String>(contentHash);
    }
    map['identity_key'] = Variable<String>(identityKey);
    map['availability'] = Variable<String>(availability);
    return map;
  }

  AudioFilesCompanion toCompanion(bool nullToAbsent) {
    return AudioFilesCompanion(
      id: Value(id),
      sourceId: Value(sourceId),
      externalId: Value(externalId),
      uri: Value(uri),
      relativePath: Value(relativePath),
      sizeBytes: sizeBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(sizeBytes),
      mtimeMs: mtimeMs == null && nullToAbsent
          ? const Value.absent()
          : Value(mtimeMs),
      contentHash: contentHash == null && nullToAbsent
          ? const Value.absent()
          : Value(contentHash),
      identityKey: Value(identityKey),
      availability: Value(availability),
    );
  }

  factory AudioFilesData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AudioFilesData(
      id: serializer.fromJson<String>(json['id']),
      sourceId: serializer.fromJson<String>(json['sourceId']),
      externalId: serializer.fromJson<String>(json['externalId']),
      uri: serializer.fromJson<String>(json['uri']),
      relativePath: serializer.fromJson<String>(json['relativePath']),
      sizeBytes: serializer.fromJson<int?>(json['sizeBytes']),
      mtimeMs: serializer.fromJson<int?>(json['mtimeMs']),
      contentHash: serializer.fromJson<String?>(json['contentHash']),
      identityKey: serializer.fromJson<String>(json['identityKey']),
      availability: serializer.fromJson<String>(json['availability']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sourceId': serializer.toJson<String>(sourceId),
      'externalId': serializer.toJson<String>(externalId),
      'uri': serializer.toJson<String>(uri),
      'relativePath': serializer.toJson<String>(relativePath),
      'sizeBytes': serializer.toJson<int?>(sizeBytes),
      'mtimeMs': serializer.toJson<int?>(mtimeMs),
      'contentHash': serializer.toJson<String?>(contentHash),
      'identityKey': serializer.toJson<String>(identityKey),
      'availability': serializer.toJson<String>(availability),
    };
  }

  AudioFilesData copyWith({
    String? id,
    String? sourceId,
    String? externalId,
    String? uri,
    String? relativePath,
    Value<int?> sizeBytes = const Value.absent(),
    Value<int?> mtimeMs = const Value.absent(),
    Value<String?> contentHash = const Value.absent(),
    String? identityKey,
    String? availability,
  }) => AudioFilesData(
    id: id ?? this.id,
    sourceId: sourceId ?? this.sourceId,
    externalId: externalId ?? this.externalId,
    uri: uri ?? this.uri,
    relativePath: relativePath ?? this.relativePath,
    sizeBytes: sizeBytes.present ? sizeBytes.value : this.sizeBytes,
    mtimeMs: mtimeMs.present ? mtimeMs.value : this.mtimeMs,
    contentHash: contentHash.present ? contentHash.value : this.contentHash,
    identityKey: identityKey ?? this.identityKey,
    availability: availability ?? this.availability,
  );
  AudioFilesData copyWithCompanion(AudioFilesCompanion data) {
    return AudioFilesData(
      id: data.id.present ? data.id.value : this.id,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
      uri: data.uri.present ? data.uri.value : this.uri,
      relativePath: data.relativePath.present
          ? data.relativePath.value
          : this.relativePath,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      mtimeMs: data.mtimeMs.present ? data.mtimeMs.value : this.mtimeMs,
      contentHash: data.contentHash.present
          ? data.contentHash.value
          : this.contentHash,
      identityKey: data.identityKey.present
          ? data.identityKey.value
          : this.identityKey,
      availability: data.availability.present
          ? data.availability.value
          : this.availability,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AudioFilesData(')
          ..write('id: $id, ')
          ..write('sourceId: $sourceId, ')
          ..write('externalId: $externalId, ')
          ..write('uri: $uri, ')
          ..write('relativePath: $relativePath, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('mtimeMs: $mtimeMs, ')
          ..write('contentHash: $contentHash, ')
          ..write('identityKey: $identityKey, ')
          ..write('availability: $availability')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sourceId,
    externalId,
    uri,
    relativePath,
    sizeBytes,
    mtimeMs,
    contentHash,
    identityKey,
    availability,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AudioFilesData &&
          other.id == this.id &&
          other.sourceId == this.sourceId &&
          other.externalId == this.externalId &&
          other.uri == this.uri &&
          other.relativePath == this.relativePath &&
          other.sizeBytes == this.sizeBytes &&
          other.mtimeMs == this.mtimeMs &&
          other.contentHash == this.contentHash &&
          other.identityKey == this.identityKey &&
          other.availability == this.availability);
}

class AudioFilesCompanion extends UpdateCompanion<AudioFilesData> {
  final Value<String> id;
  final Value<String> sourceId;
  final Value<String> externalId;
  final Value<String> uri;
  final Value<String> relativePath;
  final Value<int?> sizeBytes;
  final Value<int?> mtimeMs;
  final Value<String?> contentHash;
  final Value<String> identityKey;
  final Value<String> availability;
  final Value<int> rowid;
  const AudioFilesCompanion({
    this.id = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.externalId = const Value.absent(),
    this.uri = const Value.absent(),
    this.relativePath = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.mtimeMs = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.identityKey = const Value.absent(),
    this.availability = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AudioFilesCompanion.insert({
    required String id,
    required String sourceId,
    required String externalId,
    required String uri,
    required String relativePath,
    this.sizeBytes = const Value.absent(),
    this.mtimeMs = const Value.absent(),
    this.contentHash = const Value.absent(),
    required String identityKey,
    this.availability = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sourceId = Value(sourceId),
       externalId = Value(externalId),
       uri = Value(uri),
       relativePath = Value(relativePath),
       identityKey = Value(identityKey);
  static Insertable<AudioFilesData> custom({
    Expression<String>? id,
    Expression<String>? sourceId,
    Expression<String>? externalId,
    Expression<String>? uri,
    Expression<String>? relativePath,
    Expression<int>? sizeBytes,
    Expression<int>? mtimeMs,
    Expression<String>? contentHash,
    Expression<String>? identityKey,
    Expression<String>? availability,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceId != null) 'source_id': sourceId,
      if (externalId != null) 'external_id': externalId,
      if (uri != null) 'uri': uri,
      if (relativePath != null) 'relative_path': relativePath,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (mtimeMs != null) 'mtime_ms': mtimeMs,
      if (contentHash != null) 'content_hash': contentHash,
      if (identityKey != null) 'identity_key': identityKey,
      if (availability != null) 'availability': availability,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AudioFilesCompanion copyWith({
    Value<String>? id,
    Value<String>? sourceId,
    Value<String>? externalId,
    Value<String>? uri,
    Value<String>? relativePath,
    Value<int?>? sizeBytes,
    Value<int?>? mtimeMs,
    Value<String?>? contentHash,
    Value<String>? identityKey,
    Value<String>? availability,
    Value<int>? rowid,
  }) {
    return AudioFilesCompanion(
      id: id ?? this.id,
      sourceId: sourceId ?? this.sourceId,
      externalId: externalId ?? this.externalId,
      uri: uri ?? this.uri,
      relativePath: relativePath ?? this.relativePath,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      mtimeMs: mtimeMs ?? this.mtimeMs,
      contentHash: contentHash ?? this.contentHash,
      identityKey: identityKey ?? this.identityKey,
      availability: availability ?? this.availability,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    if (uri.present) {
      map['uri'] = Variable<String>(uri.value);
    }
    if (relativePath.present) {
      map['relative_path'] = Variable<String>(relativePath.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (mtimeMs.present) {
      map['mtime_ms'] = Variable<int>(mtimeMs.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (identityKey.present) {
      map['identity_key'] = Variable<String>(identityKey.value);
    }
    if (availability.present) {
      map['availability'] = Variable<String>(availability.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AudioFilesCompanion(')
          ..write('id: $id, ')
          ..write('sourceId: $sourceId, ')
          ..write('externalId: $externalId, ')
          ..write('uri: $uri, ')
          ..write('relativePath: $relativePath, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('mtimeMs: $mtimeMs, ')
          ..write('contentHash: $contentHash, ')
          ..write('identityKey: $identityKey, ')
          ..write('availability: $availability, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Artists extends Table with TableInfo<Artists, ArtistsData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Artists(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> normalizedName = GeneratedColumn<String>(
    'normalized_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> artworkRef = GeneratedColumn<String>(
    'artwork_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, normalizedName, artworkRef];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'artists';
  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ArtistsData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ArtistsData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      normalizedName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}normalized_name'],
      )!,
      artworkRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artwork_ref'],
      ),
    );
  }

  @override
  Artists createAlias(String alias) {
    return Artists(attachedDatabase, alias);
  }
}

class ArtistsData extends DataClass implements Insertable<ArtistsData> {
  final String id;
  final String name;
  final String normalizedName;
  final String? artworkRef;
  const ArtistsData({
    required this.id,
    required this.name,
    required this.normalizedName,
    this.artworkRef,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['normalized_name'] = Variable<String>(normalizedName);
    if (!nullToAbsent || artworkRef != null) {
      map['artwork_ref'] = Variable<String>(artworkRef);
    }
    return map;
  }

  ArtistsCompanion toCompanion(bool nullToAbsent) {
    return ArtistsCompanion(
      id: Value(id),
      name: Value(name),
      normalizedName: Value(normalizedName),
      artworkRef: artworkRef == null && nullToAbsent
          ? const Value.absent()
          : Value(artworkRef),
    );
  }

  factory ArtistsData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ArtistsData(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      normalizedName: serializer.fromJson<String>(json['normalizedName']),
      artworkRef: serializer.fromJson<String?>(json['artworkRef']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'normalizedName': serializer.toJson<String>(normalizedName),
      'artworkRef': serializer.toJson<String?>(artworkRef),
    };
  }

  ArtistsData copyWith({
    String? id,
    String? name,
    String? normalizedName,
    Value<String?> artworkRef = const Value.absent(),
  }) => ArtistsData(
    id: id ?? this.id,
    name: name ?? this.name,
    normalizedName: normalizedName ?? this.normalizedName,
    artworkRef: artworkRef.present ? artworkRef.value : this.artworkRef,
  );
  ArtistsData copyWithCompanion(ArtistsCompanion data) {
    return ArtistsData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      normalizedName: data.normalizedName.present
          ? data.normalizedName.value
          : this.normalizedName,
      artworkRef: data.artworkRef.present
          ? data.artworkRef.value
          : this.artworkRef,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ArtistsData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('normalizedName: $normalizedName, ')
          ..write('artworkRef: $artworkRef')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, normalizedName, artworkRef);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ArtistsData &&
          other.id == this.id &&
          other.name == this.name &&
          other.normalizedName == this.normalizedName &&
          other.artworkRef == this.artworkRef);
}

class ArtistsCompanion extends UpdateCompanion<ArtistsData> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> normalizedName;
  final Value<String?> artworkRef;
  final Value<int> rowid;
  const ArtistsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.normalizedName = const Value.absent(),
    this.artworkRef = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ArtistsCompanion.insert({
    required String id,
    required String name,
    required String normalizedName,
    this.artworkRef = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       normalizedName = Value(normalizedName);
  static Insertable<ArtistsData> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? normalizedName,
    Expression<String>? artworkRef,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (normalizedName != null) 'normalized_name': normalizedName,
      if (artworkRef != null) 'artwork_ref': artworkRef,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ArtistsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? normalizedName,
    Value<String?>? artworkRef,
    Value<int>? rowid,
  }) {
    return ArtistsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      normalizedName: normalizedName ?? this.normalizedName,
      artworkRef: artworkRef ?? this.artworkRef,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (normalizedName.present) {
      map['normalized_name'] = Variable<String>(normalizedName.value);
    }
    if (artworkRef.present) {
      map['artwork_ref'] = Variable<String>(artworkRef.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ArtistsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('normalizedName: $normalizedName, ')
          ..write('artworkRef: $artworkRef, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Tracks extends Table with TableInfo<Tracks, TracksData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Tracks(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> identityKey = GeneratedColumn<String>(
    'identity_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  late final GeneratedColumn<String> primaryFileId = GeneratedColumn<String>(
    'primary_file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES audio_files (id)',
    ),
  );
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> artistId = GeneratedColumn<String>(
    'artist_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES artists (id)',
    ),
  );
  late final GeneratedColumn<String> albumName = GeneratedColumn<String>(
    'album_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  late final GeneratedColumn<String> container = GeneratedColumn<String>(
    'container',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  late final GeneratedColumn<String> codec = GeneratedColumn<String>(
    'codec',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  late final GeneratedColumn<String> titleSource = GeneratedColumn<String>(
    'title_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const CustomExpression('\'embedded\''),
  );
  late final GeneratedColumn<String> artistSource = GeneratedColumn<String>(
    'artist_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const CustomExpression('\'embedded\''),
  );
  late final GeneratedColumn<String> artworkRef = GeneratedColumn<String>(
    'artwork_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    identityKey,
    primaryFileId,
    title,
    artistId,
    albumName,
    durationMs,
    mimeType,
    container,
    codec,
    titleSource,
    artistSource,
    artworkRef,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tracks';
  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TracksData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TracksData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      identityKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}identity_key'],
      )!,
      primaryFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}primary_file_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      artistId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artist_id'],
      ),
      albumName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}album_name'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      ),
      container: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}container'],
      ),
      codec: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}codec'],
      ),
      titleSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_source'],
      )!,
      artistSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artist_source'],
      )!,
      artworkRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artwork_ref'],
      ),
    );
  }

  @override
  Tracks createAlias(String alias) {
    return Tracks(attachedDatabase, alias);
  }
}

class TracksData extends DataClass implements Insertable<TracksData> {
  final String id;
  final String identityKey;
  final String primaryFileId;
  final String title;
  final String? artistId;
  final String? albumName;
  final int? durationMs;
  final String? mimeType;
  final String? container;
  final String? codec;
  final String titleSource;
  final String artistSource;
  final String? artworkRef;
  const TracksData({
    required this.id,
    required this.identityKey,
    required this.primaryFileId,
    required this.title,
    this.artistId,
    this.albumName,
    this.durationMs,
    this.mimeType,
    this.container,
    this.codec,
    required this.titleSource,
    required this.artistSource,
    this.artworkRef,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['identity_key'] = Variable<String>(identityKey);
    map['primary_file_id'] = Variable<String>(primaryFileId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || artistId != null) {
      map['artist_id'] = Variable<String>(artistId);
    }
    if (!nullToAbsent || albumName != null) {
      map['album_name'] = Variable<String>(albumName);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    if (!nullToAbsent || mimeType != null) {
      map['mime_type'] = Variable<String>(mimeType);
    }
    if (!nullToAbsent || container != null) {
      map['container'] = Variable<String>(container);
    }
    if (!nullToAbsent || codec != null) {
      map['codec'] = Variable<String>(codec);
    }
    map['title_source'] = Variable<String>(titleSource);
    map['artist_source'] = Variable<String>(artistSource);
    if (!nullToAbsent || artworkRef != null) {
      map['artwork_ref'] = Variable<String>(artworkRef);
    }
    return map;
  }

  TracksCompanion toCompanion(bool nullToAbsent) {
    return TracksCompanion(
      id: Value(id),
      identityKey: Value(identityKey),
      primaryFileId: Value(primaryFileId),
      title: Value(title),
      artistId: artistId == null && nullToAbsent
          ? const Value.absent()
          : Value(artistId),
      albumName: albumName == null && nullToAbsent
          ? const Value.absent()
          : Value(albumName),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      mimeType: mimeType == null && nullToAbsent
          ? const Value.absent()
          : Value(mimeType),
      container: container == null && nullToAbsent
          ? const Value.absent()
          : Value(container),
      codec: codec == null && nullToAbsent
          ? const Value.absent()
          : Value(codec),
      titleSource: Value(titleSource),
      artistSource: Value(artistSource),
      artworkRef: artworkRef == null && nullToAbsent
          ? const Value.absent()
          : Value(artworkRef),
    );
  }

  factory TracksData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TracksData(
      id: serializer.fromJson<String>(json['id']),
      identityKey: serializer.fromJson<String>(json['identityKey']),
      primaryFileId: serializer.fromJson<String>(json['primaryFileId']),
      title: serializer.fromJson<String>(json['title']),
      artistId: serializer.fromJson<String?>(json['artistId']),
      albumName: serializer.fromJson<String?>(json['albumName']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      mimeType: serializer.fromJson<String?>(json['mimeType']),
      container: serializer.fromJson<String?>(json['container']),
      codec: serializer.fromJson<String?>(json['codec']),
      titleSource: serializer.fromJson<String>(json['titleSource']),
      artistSource: serializer.fromJson<String>(json['artistSource']),
      artworkRef: serializer.fromJson<String?>(json['artworkRef']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'identityKey': serializer.toJson<String>(identityKey),
      'primaryFileId': serializer.toJson<String>(primaryFileId),
      'title': serializer.toJson<String>(title),
      'artistId': serializer.toJson<String?>(artistId),
      'albumName': serializer.toJson<String?>(albumName),
      'durationMs': serializer.toJson<int?>(durationMs),
      'mimeType': serializer.toJson<String?>(mimeType),
      'container': serializer.toJson<String?>(container),
      'codec': serializer.toJson<String?>(codec),
      'titleSource': serializer.toJson<String>(titleSource),
      'artistSource': serializer.toJson<String>(artistSource),
      'artworkRef': serializer.toJson<String?>(artworkRef),
    };
  }

  TracksData copyWith({
    String? id,
    String? identityKey,
    String? primaryFileId,
    String? title,
    Value<String?> artistId = const Value.absent(),
    Value<String?> albumName = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
    Value<String?> mimeType = const Value.absent(),
    Value<String?> container = const Value.absent(),
    Value<String?> codec = const Value.absent(),
    String? titleSource,
    String? artistSource,
    Value<String?> artworkRef = const Value.absent(),
  }) => TracksData(
    id: id ?? this.id,
    identityKey: identityKey ?? this.identityKey,
    primaryFileId: primaryFileId ?? this.primaryFileId,
    title: title ?? this.title,
    artistId: artistId.present ? artistId.value : this.artistId,
    albumName: albumName.present ? albumName.value : this.albumName,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    mimeType: mimeType.present ? mimeType.value : this.mimeType,
    container: container.present ? container.value : this.container,
    codec: codec.present ? codec.value : this.codec,
    titleSource: titleSource ?? this.titleSource,
    artistSource: artistSource ?? this.artistSource,
    artworkRef: artworkRef.present ? artworkRef.value : this.artworkRef,
  );
  TracksData copyWithCompanion(TracksCompanion data) {
    return TracksData(
      id: data.id.present ? data.id.value : this.id,
      identityKey: data.identityKey.present
          ? data.identityKey.value
          : this.identityKey,
      primaryFileId: data.primaryFileId.present
          ? data.primaryFileId.value
          : this.primaryFileId,
      title: data.title.present ? data.title.value : this.title,
      artistId: data.artistId.present ? data.artistId.value : this.artistId,
      albumName: data.albumName.present ? data.albumName.value : this.albumName,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      container: data.container.present ? data.container.value : this.container,
      codec: data.codec.present ? data.codec.value : this.codec,
      titleSource: data.titleSource.present
          ? data.titleSource.value
          : this.titleSource,
      artistSource: data.artistSource.present
          ? data.artistSource.value
          : this.artistSource,
      artworkRef: data.artworkRef.present
          ? data.artworkRef.value
          : this.artworkRef,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TracksData(')
          ..write('id: $id, ')
          ..write('identityKey: $identityKey, ')
          ..write('primaryFileId: $primaryFileId, ')
          ..write('title: $title, ')
          ..write('artistId: $artistId, ')
          ..write('albumName: $albumName, ')
          ..write('durationMs: $durationMs, ')
          ..write('mimeType: $mimeType, ')
          ..write('container: $container, ')
          ..write('codec: $codec, ')
          ..write('titleSource: $titleSource, ')
          ..write('artistSource: $artistSource, ')
          ..write('artworkRef: $artworkRef')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    identityKey,
    primaryFileId,
    title,
    artistId,
    albumName,
    durationMs,
    mimeType,
    container,
    codec,
    titleSource,
    artistSource,
    artworkRef,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TracksData &&
          other.id == this.id &&
          other.identityKey == this.identityKey &&
          other.primaryFileId == this.primaryFileId &&
          other.title == this.title &&
          other.artistId == this.artistId &&
          other.albumName == this.albumName &&
          other.durationMs == this.durationMs &&
          other.mimeType == this.mimeType &&
          other.container == this.container &&
          other.codec == this.codec &&
          other.titleSource == this.titleSource &&
          other.artistSource == this.artistSource &&
          other.artworkRef == this.artworkRef);
}

class TracksCompanion extends UpdateCompanion<TracksData> {
  final Value<String> id;
  final Value<String> identityKey;
  final Value<String> primaryFileId;
  final Value<String> title;
  final Value<String?> artistId;
  final Value<String?> albumName;
  final Value<int?> durationMs;
  final Value<String?> mimeType;
  final Value<String?> container;
  final Value<String?> codec;
  final Value<String> titleSource;
  final Value<String> artistSource;
  final Value<String?> artworkRef;
  final Value<int> rowid;
  const TracksCompanion({
    this.id = const Value.absent(),
    this.identityKey = const Value.absent(),
    this.primaryFileId = const Value.absent(),
    this.title = const Value.absent(),
    this.artistId = const Value.absent(),
    this.albumName = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.container = const Value.absent(),
    this.codec = const Value.absent(),
    this.titleSource = const Value.absent(),
    this.artistSource = const Value.absent(),
    this.artworkRef = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TracksCompanion.insert({
    required String id,
    required String identityKey,
    required String primaryFileId,
    required String title,
    this.artistId = const Value.absent(),
    this.albumName = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.container = const Value.absent(),
    this.codec = const Value.absent(),
    this.titleSource = const Value.absent(),
    this.artistSource = const Value.absent(),
    this.artworkRef = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       identityKey = Value(identityKey),
       primaryFileId = Value(primaryFileId),
       title = Value(title);
  static Insertable<TracksData> custom({
    Expression<String>? id,
    Expression<String>? identityKey,
    Expression<String>? primaryFileId,
    Expression<String>? title,
    Expression<String>? artistId,
    Expression<String>? albumName,
    Expression<int>? durationMs,
    Expression<String>? mimeType,
    Expression<String>? container,
    Expression<String>? codec,
    Expression<String>? titleSource,
    Expression<String>? artistSource,
    Expression<String>? artworkRef,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (identityKey != null) 'identity_key': identityKey,
      if (primaryFileId != null) 'primary_file_id': primaryFileId,
      if (title != null) 'title': title,
      if (artistId != null) 'artist_id': artistId,
      if (albumName != null) 'album_name': albumName,
      if (durationMs != null) 'duration_ms': durationMs,
      if (mimeType != null) 'mime_type': mimeType,
      if (container != null) 'container': container,
      if (codec != null) 'codec': codec,
      if (titleSource != null) 'title_source': titleSource,
      if (artistSource != null) 'artist_source': artistSource,
      if (artworkRef != null) 'artwork_ref': artworkRef,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TracksCompanion copyWith({
    Value<String>? id,
    Value<String>? identityKey,
    Value<String>? primaryFileId,
    Value<String>? title,
    Value<String?>? artistId,
    Value<String?>? albumName,
    Value<int?>? durationMs,
    Value<String?>? mimeType,
    Value<String?>? container,
    Value<String?>? codec,
    Value<String>? titleSource,
    Value<String>? artistSource,
    Value<String?>? artworkRef,
    Value<int>? rowid,
  }) {
    return TracksCompanion(
      id: id ?? this.id,
      identityKey: identityKey ?? this.identityKey,
      primaryFileId: primaryFileId ?? this.primaryFileId,
      title: title ?? this.title,
      artistId: artistId ?? this.artistId,
      albumName: albumName ?? this.albumName,
      durationMs: durationMs ?? this.durationMs,
      mimeType: mimeType ?? this.mimeType,
      container: container ?? this.container,
      codec: codec ?? this.codec,
      titleSource: titleSource ?? this.titleSource,
      artistSource: artistSource ?? this.artistSource,
      artworkRef: artworkRef ?? this.artworkRef,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (identityKey.present) {
      map['identity_key'] = Variable<String>(identityKey.value);
    }
    if (primaryFileId.present) {
      map['primary_file_id'] = Variable<String>(primaryFileId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (artistId.present) {
      map['artist_id'] = Variable<String>(artistId.value);
    }
    if (albumName.present) {
      map['album_name'] = Variable<String>(albumName.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (container.present) {
      map['container'] = Variable<String>(container.value);
    }
    if (codec.present) {
      map['codec'] = Variable<String>(codec.value);
    }
    if (titleSource.present) {
      map['title_source'] = Variable<String>(titleSource.value);
    }
    if (artistSource.present) {
      map['artist_source'] = Variable<String>(artistSource.value);
    }
    if (artworkRef.present) {
      map['artwork_ref'] = Variable<String>(artworkRef.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TracksCompanion(')
          ..write('id: $id, ')
          ..write('identityKey: $identityKey, ')
          ..write('primaryFileId: $primaryFileId, ')
          ..write('title: $title, ')
          ..write('artistId: $artistId, ')
          ..write('albumName: $albumName, ')
          ..write('durationMs: $durationMs, ')
          ..write('mimeType: $mimeType, ')
          ..write('container: $container, ')
          ..write('codec: $codec, ')
          ..write('titleSource: $titleSource, ')
          ..write('artistSource: $artistSource, ')
          ..write('artworkRef: $artworkRef, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Genres extends Table with TableInfo<Genres, GenresData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Genres(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<bool> isPreset = GeneratedColumn<bool>(
    'is_preset',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_preset" IN (0, 1))',
    ),
    defaultValue: const CustomExpression('0'),
  );
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, isPreset, sortOrder];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'genres';
  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GenresData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GenresData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      isPreset: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_preset'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  Genres createAlias(String alias) {
    return Genres(attachedDatabase, alias);
  }
}

class GenresData extends DataClass implements Insertable<GenresData> {
  final String id;
  final String name;
  final bool isPreset;
  final int sortOrder;
  const GenresData({
    required this.id,
    required this.name,
    required this.isPreset,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['is_preset'] = Variable<bool>(isPreset);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  GenresCompanion toCompanion(bool nullToAbsent) {
    return GenresCompanion(
      id: Value(id),
      name: Value(name),
      isPreset: Value(isPreset),
      sortOrder: Value(sortOrder),
    );
  }

  factory GenresData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GenresData(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      isPreset: serializer.fromJson<bool>(json['isPreset']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'isPreset': serializer.toJson<bool>(isPreset),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  GenresData copyWith({
    String? id,
    String? name,
    bool? isPreset,
    int? sortOrder,
  }) => GenresData(
    id: id ?? this.id,
    name: name ?? this.name,
    isPreset: isPreset ?? this.isPreset,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  GenresData copyWithCompanion(GenresCompanion data) {
    return GenresData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      isPreset: data.isPreset.present ? data.isPreset.value : this.isPreset,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GenresData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('isPreset: $isPreset, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, isPreset, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GenresData &&
          other.id == this.id &&
          other.name == this.name &&
          other.isPreset == this.isPreset &&
          other.sortOrder == this.sortOrder);
}

class GenresCompanion extends UpdateCompanion<GenresData> {
  final Value<String> id;
  final Value<String> name;
  final Value<bool> isPreset;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const GenresCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.isPreset = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GenresCompanion.insert({
    required String id,
    required String name,
    this.isPreset = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<GenresData> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<bool>? isPreset,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (isPreset != null) 'is_preset': isPreset,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GenresCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<bool>? isPreset,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return GenresCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      isPreset: isPreset ?? this.isPreset,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (isPreset.present) {
      map['is_preset'] = Variable<bool>(isPreset.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GenresCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('isPreset: $isPreset, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TrackGenres extends Table with TableInfo<TrackGenres, TrackGenresData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TrackGenres(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<String> trackId = GeneratedColumn<String>(
    'track_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tracks (id)',
    ),
  );
  late final GeneratedColumn<String> genreId = GeneratedColumn<String>(
    'genre_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES genres (id)',
    ),
  );
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> rawTagValue = GeneratedColumn<String>(
    'raw_tag_value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [trackId, genreId, origin, rawTagValue];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'track_genres';
  @override
  Set<GeneratedColumn> get $primaryKey => {trackId, genreId, origin};
  @override
  TrackGenresData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackGenresData(
      trackId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_id'],
      )!,
      genreId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genre_id'],
      )!,
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin'],
      )!,
      rawTagValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_tag_value'],
      )!,
    );
  }

  @override
  TrackGenres createAlias(String alias) {
    return TrackGenres(attachedDatabase, alias);
  }
}

class TrackGenresData extends DataClass implements Insertable<TrackGenresData> {
  final String trackId;
  final String genreId;
  final String origin;
  final String rawTagValue;
  const TrackGenresData({
    required this.trackId,
    required this.genreId,
    required this.origin,
    required this.rawTagValue,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['track_id'] = Variable<String>(trackId);
    map['genre_id'] = Variable<String>(genreId);
    map['origin'] = Variable<String>(origin);
    map['raw_tag_value'] = Variable<String>(rawTagValue);
    return map;
  }

  TrackGenresCompanion toCompanion(bool nullToAbsent) {
    return TrackGenresCompanion(
      trackId: Value(trackId),
      genreId: Value(genreId),
      origin: Value(origin),
      rawTagValue: Value(rawTagValue),
    );
  }

  factory TrackGenresData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackGenresData(
      trackId: serializer.fromJson<String>(json['trackId']),
      genreId: serializer.fromJson<String>(json['genreId']),
      origin: serializer.fromJson<String>(json['origin']),
      rawTagValue: serializer.fromJson<String>(json['rawTagValue']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'trackId': serializer.toJson<String>(trackId),
      'genreId': serializer.toJson<String>(genreId),
      'origin': serializer.toJson<String>(origin),
      'rawTagValue': serializer.toJson<String>(rawTagValue),
    };
  }

  TrackGenresData copyWith({
    String? trackId,
    String? genreId,
    String? origin,
    String? rawTagValue,
  }) => TrackGenresData(
    trackId: trackId ?? this.trackId,
    genreId: genreId ?? this.genreId,
    origin: origin ?? this.origin,
    rawTagValue: rawTagValue ?? this.rawTagValue,
  );
  TrackGenresData copyWithCompanion(TrackGenresCompanion data) {
    return TrackGenresData(
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
      genreId: data.genreId.present ? data.genreId.value : this.genreId,
      origin: data.origin.present ? data.origin.value : this.origin,
      rawTagValue: data.rawTagValue.present
          ? data.rawTagValue.value
          : this.rawTagValue,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackGenresData(')
          ..write('trackId: $trackId, ')
          ..write('genreId: $genreId, ')
          ..write('origin: $origin, ')
          ..write('rawTagValue: $rawTagValue')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(trackId, genreId, origin, rawTagValue);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrackGenresData &&
          other.trackId == this.trackId &&
          other.genreId == this.genreId &&
          other.origin == this.origin &&
          other.rawTagValue == this.rawTagValue);
}

class TrackGenresCompanion extends UpdateCompanion<TrackGenresData> {
  final Value<String> trackId;
  final Value<String> genreId;
  final Value<String> origin;
  final Value<String> rawTagValue;
  final Value<int> rowid;
  const TrackGenresCompanion({
    this.trackId = const Value.absent(),
    this.genreId = const Value.absent(),
    this.origin = const Value.absent(),
    this.rawTagValue = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TrackGenresCompanion.insert({
    required String trackId,
    required String genreId,
    required String origin,
    required String rawTagValue,
    this.rowid = const Value.absent(),
  }) : trackId = Value(trackId),
       genreId = Value(genreId),
       origin = Value(origin),
       rawTagValue = Value(rawTagValue);
  static Insertable<TrackGenresData> custom({
    Expression<String>? trackId,
    Expression<String>? genreId,
    Expression<String>? origin,
    Expression<String>? rawTagValue,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (trackId != null) 'track_id': trackId,
      if (genreId != null) 'genre_id': genreId,
      if (origin != null) 'origin': origin,
      if (rawTagValue != null) 'raw_tag_value': rawTagValue,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TrackGenresCompanion copyWith({
    Value<String>? trackId,
    Value<String>? genreId,
    Value<String>? origin,
    Value<String>? rawTagValue,
    Value<int>? rowid,
  }) {
    return TrackGenresCompanion(
      trackId: trackId ?? this.trackId,
      genreId: genreId ?? this.genreId,
      origin: origin ?? this.origin,
      rawTagValue: rawTagValue ?? this.rawTagValue,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (trackId.present) {
      map['track_id'] = Variable<String>(trackId.value);
    }
    if (genreId.present) {
      map['genre_id'] = Variable<String>(genreId.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (rawTagValue.present) {
      map['raw_tag_value'] = Variable<String>(rawTagValue.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrackGenresCompanion(')
          ..write('trackId: $trackId, ')
          ..write('genreId: $genreId, ')
          ..write('origin: $origin, ')
          ..write('rawTagValue: $rawTagValue, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TrackGenreTags extends Table
    with TableInfo<TrackGenreTags, TrackGenreTagsData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TrackGenreTags(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  late final GeneratedColumn<String> trackId = GeneratedColumn<String>(
    'track_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tracks (id)',
    ),
  );
  late final GeneratedColumn<String> genreId = GeneratedColumn<String>(
    'genre_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES genres (id)',
    ),
  );
  late final GeneratedColumn<String> rawTagValue = GeneratedColumn<String>(
    'raw_tag_value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    trackId,
    genreId,
    rawTagValue,
    position,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'track_genre_tags';
  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrackGenreTagsData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackGenreTagsData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      trackId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_id'],
      )!,
      genreId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genre_id'],
      )!,
      rawTagValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_tag_value'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  TrackGenreTags createAlias(String alias) {
    return TrackGenreTags(attachedDatabase, alias);
  }
}

class TrackGenreTagsData extends DataClass
    implements Insertable<TrackGenreTagsData> {
  final int id;
  final String trackId;
  final String genreId;
  final String rawTagValue;
  final int position;
  const TrackGenreTagsData({
    required this.id,
    required this.trackId,
    required this.genreId,
    required this.rawTagValue,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['track_id'] = Variable<String>(trackId);
    map['genre_id'] = Variable<String>(genreId);
    map['raw_tag_value'] = Variable<String>(rawTagValue);
    map['position'] = Variable<int>(position);
    return map;
  }

  TrackGenreTagsCompanion toCompanion(bool nullToAbsent) {
    return TrackGenreTagsCompanion(
      id: Value(id),
      trackId: Value(trackId),
      genreId: Value(genreId),
      rawTagValue: Value(rawTagValue),
      position: Value(position),
    );
  }

  factory TrackGenreTagsData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackGenreTagsData(
      id: serializer.fromJson<int>(json['id']),
      trackId: serializer.fromJson<String>(json['trackId']),
      genreId: serializer.fromJson<String>(json['genreId']),
      rawTagValue: serializer.fromJson<String>(json['rawTagValue']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'trackId': serializer.toJson<String>(trackId),
      'genreId': serializer.toJson<String>(genreId),
      'rawTagValue': serializer.toJson<String>(rawTagValue),
      'position': serializer.toJson<int>(position),
    };
  }

  TrackGenreTagsData copyWith({
    int? id,
    String? trackId,
    String? genreId,
    String? rawTagValue,
    int? position,
  }) => TrackGenreTagsData(
    id: id ?? this.id,
    trackId: trackId ?? this.trackId,
    genreId: genreId ?? this.genreId,
    rawTagValue: rawTagValue ?? this.rawTagValue,
    position: position ?? this.position,
  );
  TrackGenreTagsData copyWithCompanion(TrackGenreTagsCompanion data) {
    return TrackGenreTagsData(
      id: data.id.present ? data.id.value : this.id,
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
      genreId: data.genreId.present ? data.genreId.value : this.genreId,
      rawTagValue: data.rawTagValue.present
          ? data.rawTagValue.value
          : this.rawTagValue,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackGenreTagsData(')
          ..write('id: $id, ')
          ..write('trackId: $trackId, ')
          ..write('genreId: $genreId, ')
          ..write('rawTagValue: $rawTagValue, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, trackId, genreId, rawTagValue, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrackGenreTagsData &&
          other.id == this.id &&
          other.trackId == this.trackId &&
          other.genreId == this.genreId &&
          other.rawTagValue == this.rawTagValue &&
          other.position == this.position);
}

class TrackGenreTagsCompanion extends UpdateCompanion<TrackGenreTagsData> {
  final Value<int> id;
  final Value<String> trackId;
  final Value<String> genreId;
  final Value<String> rawTagValue;
  final Value<int> position;
  const TrackGenreTagsCompanion({
    this.id = const Value.absent(),
    this.trackId = const Value.absent(),
    this.genreId = const Value.absent(),
    this.rawTagValue = const Value.absent(),
    this.position = const Value.absent(),
  });
  TrackGenreTagsCompanion.insert({
    this.id = const Value.absent(),
    required String trackId,
    required String genreId,
    required String rawTagValue,
    required int position,
  }) : trackId = Value(trackId),
       genreId = Value(genreId),
       rawTagValue = Value(rawTagValue),
       position = Value(position);
  static Insertable<TrackGenreTagsData> custom({
    Expression<int>? id,
    Expression<String>? trackId,
    Expression<String>? genreId,
    Expression<String>? rawTagValue,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (trackId != null) 'track_id': trackId,
      if (genreId != null) 'genre_id': genreId,
      if (rawTagValue != null) 'raw_tag_value': rawTagValue,
      if (position != null) 'position': position,
    });
  }

  TrackGenreTagsCompanion copyWith({
    Value<int>? id,
    Value<String>? trackId,
    Value<String>? genreId,
    Value<String>? rawTagValue,
    Value<int>? position,
  }) {
    return TrackGenreTagsCompanion(
      id: id ?? this.id,
      trackId: trackId ?? this.trackId,
      genreId: genreId ?? this.genreId,
      rawTagValue: rawTagValue ?? this.rawTagValue,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (trackId.present) {
      map['track_id'] = Variable<String>(trackId.value);
    }
    if (genreId.present) {
      map['genre_id'] = Variable<String>(genreId.value);
    }
    if (rawTagValue.present) {
      map['raw_tag_value'] = Variable<String>(rawTagValue.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrackGenreTagsCompanion(')
          ..write('id: $id, ')
          ..write('trackId: $trackId, ')
          ..write('genreId: $genreId, ')
          ..write('rawTagValue: $rawTagValue, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class ScanJobs extends Table with TableInfo<ScanJobs, ScanJobsData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ScanJobs(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sources (id)',
    ),
  );
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<int> processedCount = GeneratedColumn<int>(
    'processed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const CustomExpression('0'),
  );
  late final GeneratedColumn<int> totalCount = GeneratedColumn<int>(
    'total_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  late final GeneratedColumn<String> errorSummary = GeneratedColumn<String>(
    'error_summary',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<int> finishedAt = GeneratedColumn<int>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourceId,
    status,
    processedCount,
    totalCount,
    errorSummary,
    startedAt,
    finishedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scan_jobs';
  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScanJobsData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScanJobsData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      processedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}processed_count'],
      )!,
      totalCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_count'],
      ),
      errorSummary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_summary'],
      ),
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at'],
      )!,
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}finished_at'],
      ),
    );
  }

  @override
  ScanJobs createAlias(String alias) {
    return ScanJobs(attachedDatabase, alias);
  }
}

class ScanJobsData extends DataClass implements Insertable<ScanJobsData> {
  final String id;
  final String? sourceId;
  final String status;
  final int processedCount;
  final int? totalCount;
  final String? errorSummary;
  final int startedAt;
  final int? finishedAt;
  const ScanJobsData({
    required this.id,
    this.sourceId,
    required this.status,
    required this.processedCount,
    this.totalCount,
    this.errorSummary,
    required this.startedAt,
    this.finishedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || sourceId != null) {
      map['source_id'] = Variable<String>(sourceId);
    }
    map['status'] = Variable<String>(status);
    map['processed_count'] = Variable<int>(processedCount);
    if (!nullToAbsent || totalCount != null) {
      map['total_count'] = Variable<int>(totalCount);
    }
    if (!nullToAbsent || errorSummary != null) {
      map['error_summary'] = Variable<String>(errorSummary);
    }
    map['started_at'] = Variable<int>(startedAt);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<int>(finishedAt);
    }
    return map;
  }

  ScanJobsCompanion toCompanion(bool nullToAbsent) {
    return ScanJobsCompanion(
      id: Value(id),
      sourceId: sourceId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceId),
      status: Value(status),
      processedCount: Value(processedCount),
      totalCount: totalCount == null && nullToAbsent
          ? const Value.absent()
          : Value(totalCount),
      errorSummary: errorSummary == null && nullToAbsent
          ? const Value.absent()
          : Value(errorSummary),
      startedAt: Value(startedAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
    );
  }

  factory ScanJobsData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScanJobsData(
      id: serializer.fromJson<String>(json['id']),
      sourceId: serializer.fromJson<String?>(json['sourceId']),
      status: serializer.fromJson<String>(json['status']),
      processedCount: serializer.fromJson<int>(json['processedCount']),
      totalCount: serializer.fromJson<int?>(json['totalCount']),
      errorSummary: serializer.fromJson<String?>(json['errorSummary']),
      startedAt: serializer.fromJson<int>(json['startedAt']),
      finishedAt: serializer.fromJson<int?>(json['finishedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sourceId': serializer.toJson<String?>(sourceId),
      'status': serializer.toJson<String>(status),
      'processedCount': serializer.toJson<int>(processedCount),
      'totalCount': serializer.toJson<int?>(totalCount),
      'errorSummary': serializer.toJson<String?>(errorSummary),
      'startedAt': serializer.toJson<int>(startedAt),
      'finishedAt': serializer.toJson<int?>(finishedAt),
    };
  }

  ScanJobsData copyWith({
    String? id,
    Value<String?> sourceId = const Value.absent(),
    String? status,
    int? processedCount,
    Value<int?> totalCount = const Value.absent(),
    Value<String?> errorSummary = const Value.absent(),
    int? startedAt,
    Value<int?> finishedAt = const Value.absent(),
  }) => ScanJobsData(
    id: id ?? this.id,
    sourceId: sourceId.present ? sourceId.value : this.sourceId,
    status: status ?? this.status,
    processedCount: processedCount ?? this.processedCount,
    totalCount: totalCount.present ? totalCount.value : this.totalCount,
    errorSummary: errorSummary.present ? errorSummary.value : this.errorSummary,
    startedAt: startedAt ?? this.startedAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
  );
  ScanJobsData copyWithCompanion(ScanJobsCompanion data) {
    return ScanJobsData(
      id: data.id.present ? data.id.value : this.id,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      status: data.status.present ? data.status.value : this.status,
      processedCount: data.processedCount.present
          ? data.processedCount.value
          : this.processedCount,
      totalCount: data.totalCount.present
          ? data.totalCount.value
          : this.totalCount,
      errorSummary: data.errorSummary.present
          ? data.errorSummary.value
          : this.errorSummary,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScanJobsData(')
          ..write('id: $id, ')
          ..write('sourceId: $sourceId, ')
          ..write('status: $status, ')
          ..write('processedCount: $processedCount, ')
          ..write('totalCount: $totalCount, ')
          ..write('errorSummary: $errorSummary, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sourceId,
    status,
    processedCount,
    totalCount,
    errorSummary,
    startedAt,
    finishedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScanJobsData &&
          other.id == this.id &&
          other.sourceId == this.sourceId &&
          other.status == this.status &&
          other.processedCount == this.processedCount &&
          other.totalCount == this.totalCount &&
          other.errorSummary == this.errorSummary &&
          other.startedAt == this.startedAt &&
          other.finishedAt == this.finishedAt);
}

class ScanJobsCompanion extends UpdateCompanion<ScanJobsData> {
  final Value<String> id;
  final Value<String?> sourceId;
  final Value<String> status;
  final Value<int> processedCount;
  final Value<int?> totalCount;
  final Value<String?> errorSummary;
  final Value<int> startedAt;
  final Value<int?> finishedAt;
  final Value<int> rowid;
  const ScanJobsCompanion({
    this.id = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.status = const Value.absent(),
    this.processedCount = const Value.absent(),
    this.totalCount = const Value.absent(),
    this.errorSummary = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScanJobsCompanion.insert({
    required String id,
    this.sourceId = const Value.absent(),
    required String status,
    this.processedCount = const Value.absent(),
    this.totalCount = const Value.absent(),
    this.errorSummary = const Value.absent(),
    required int startedAt,
    this.finishedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       status = Value(status),
       startedAt = Value(startedAt);
  static Insertable<ScanJobsData> custom({
    Expression<String>? id,
    Expression<String>? sourceId,
    Expression<String>? status,
    Expression<int>? processedCount,
    Expression<int>? totalCount,
    Expression<String>? errorSummary,
    Expression<int>? startedAt,
    Expression<int>? finishedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceId != null) 'source_id': sourceId,
      if (status != null) 'status': status,
      if (processedCount != null) 'processed_count': processedCount,
      if (totalCount != null) 'total_count': totalCount,
      if (errorSummary != null) 'error_summary': errorSummary,
      if (startedAt != null) 'started_at': startedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScanJobsCompanion copyWith({
    Value<String>? id,
    Value<String?>? sourceId,
    Value<String>? status,
    Value<int>? processedCount,
    Value<int?>? totalCount,
    Value<String?>? errorSummary,
    Value<int>? startedAt,
    Value<int?>? finishedAt,
    Value<int>? rowid,
  }) {
    return ScanJobsCompanion(
      id: id ?? this.id,
      sourceId: sourceId ?? this.sourceId,
      status: status ?? this.status,
      processedCount: processedCount ?? this.processedCount,
      totalCount: totalCount ?? this.totalCount,
      errorSummary: errorSummary ?? this.errorSummary,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (processedCount.present) {
      map['processed_count'] = Variable<int>(processedCount.value);
    }
    if (totalCount.present) {
      map['total_count'] = Variable<int>(totalCount.value);
    }
    if (errorSummary.present) {
      map['error_summary'] = Variable<String>(errorSummary.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(startedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<int>(finishedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScanJobsCompanion(')
          ..write('id: $id, ')
          ..write('sourceId: $sourceId, ')
          ..write('status: $status, ')
          ..write('processedCount: $processedCount, ')
          ..write('totalCount: $totalCount, ')
          ..write('errorSummary: $errorSummary, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class PlaybackSnapshot extends Table
    with TableInfo<PlaybackSnapshot, PlaybackSnapshotData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  PlaybackSnapshot(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  late final GeneratedColumn<String> currentTrackId = GeneratedColumn<String>(
    'current_track_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tracks (id)',
    ),
  );
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
    'position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const CustomExpression('0'),
  );
  late final GeneratedColumn<String> queueJson = GeneratedColumn<String>(
    'queue_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const CustomExpression('\'sequence\''),
  );
  late final GeneratedColumn<int> queueVersion = GeneratedColumn<int>(
    'queue_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const CustomExpression('0'),
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    currentTrackId,
    positionMs,
    queueJson,
    mode,
    queueVersion,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playback_snapshot';
  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaybackSnapshotData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaybackSnapshotData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      currentTrackId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}current_track_id'],
      ),
      positionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position_ms'],
      )!,
      queueJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}queue_json'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      queueVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}queue_version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  PlaybackSnapshot createAlias(String alias) {
    return PlaybackSnapshot(attachedDatabase, alias);
  }
}

class PlaybackSnapshotData extends DataClass
    implements Insertable<PlaybackSnapshotData> {
  final int id;
  final String? currentTrackId;
  final int positionMs;
  final String queueJson;
  final String mode;
  final int queueVersion;
  final int updatedAt;
  const PlaybackSnapshotData({
    required this.id,
    this.currentTrackId,
    required this.positionMs,
    required this.queueJson,
    required this.mode,
    required this.queueVersion,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || currentTrackId != null) {
      map['current_track_id'] = Variable<String>(currentTrackId);
    }
    map['position_ms'] = Variable<int>(positionMs);
    map['queue_json'] = Variable<String>(queueJson);
    map['mode'] = Variable<String>(mode);
    map['queue_version'] = Variable<int>(queueVersion);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  PlaybackSnapshotCompanion toCompanion(bool nullToAbsent) {
    return PlaybackSnapshotCompanion(
      id: Value(id),
      currentTrackId: currentTrackId == null && nullToAbsent
          ? const Value.absent()
          : Value(currentTrackId),
      positionMs: Value(positionMs),
      queueJson: Value(queueJson),
      mode: Value(mode),
      queueVersion: Value(queueVersion),
      updatedAt: Value(updatedAt),
    );
  }

  factory PlaybackSnapshotData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaybackSnapshotData(
      id: serializer.fromJson<int>(json['id']),
      currentTrackId: serializer.fromJson<String?>(json['currentTrackId']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
      queueJson: serializer.fromJson<String>(json['queueJson']),
      mode: serializer.fromJson<String>(json['mode']),
      queueVersion: serializer.fromJson<int>(json['queueVersion']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'currentTrackId': serializer.toJson<String?>(currentTrackId),
      'positionMs': serializer.toJson<int>(positionMs),
      'queueJson': serializer.toJson<String>(queueJson),
      'mode': serializer.toJson<String>(mode),
      'queueVersion': serializer.toJson<int>(queueVersion),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  PlaybackSnapshotData copyWith({
    int? id,
    Value<String?> currentTrackId = const Value.absent(),
    int? positionMs,
    String? queueJson,
    String? mode,
    int? queueVersion,
    int? updatedAt,
  }) => PlaybackSnapshotData(
    id: id ?? this.id,
    currentTrackId: currentTrackId.present
        ? currentTrackId.value
        : this.currentTrackId,
    positionMs: positionMs ?? this.positionMs,
    queueJson: queueJson ?? this.queueJson,
    mode: mode ?? this.mode,
    queueVersion: queueVersion ?? this.queueVersion,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PlaybackSnapshotData copyWithCompanion(PlaybackSnapshotCompanion data) {
    return PlaybackSnapshotData(
      id: data.id.present ? data.id.value : this.id,
      currentTrackId: data.currentTrackId.present
          ? data.currentTrackId.value
          : this.currentTrackId,
      positionMs: data.positionMs.present
          ? data.positionMs.value
          : this.positionMs,
      queueJson: data.queueJson.present ? data.queueJson.value : this.queueJson,
      mode: data.mode.present ? data.mode.value : this.mode,
      queueVersion: data.queueVersion.present
          ? data.queueVersion.value
          : this.queueVersion,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackSnapshotData(')
          ..write('id: $id, ')
          ..write('currentTrackId: $currentTrackId, ')
          ..write('positionMs: $positionMs, ')
          ..write('queueJson: $queueJson, ')
          ..write('mode: $mode, ')
          ..write('queueVersion: $queueVersion, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    currentTrackId,
    positionMs,
    queueJson,
    mode,
    queueVersion,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaybackSnapshotData &&
          other.id == this.id &&
          other.currentTrackId == this.currentTrackId &&
          other.positionMs == this.positionMs &&
          other.queueJson == this.queueJson &&
          other.mode == this.mode &&
          other.queueVersion == this.queueVersion &&
          other.updatedAt == this.updatedAt);
}

class PlaybackSnapshotCompanion extends UpdateCompanion<PlaybackSnapshotData> {
  final Value<int> id;
  final Value<String?> currentTrackId;
  final Value<int> positionMs;
  final Value<String> queueJson;
  final Value<String> mode;
  final Value<int> queueVersion;
  final Value<int> updatedAt;
  const PlaybackSnapshotCompanion({
    this.id = const Value.absent(),
    this.currentTrackId = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.queueJson = const Value.absent(),
    this.mode = const Value.absent(),
    this.queueVersion = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  PlaybackSnapshotCompanion.insert({
    this.id = const Value.absent(),
    this.currentTrackId = const Value.absent(),
    this.positionMs = const Value.absent(),
    required String queueJson,
    this.mode = const Value.absent(),
    this.queueVersion = const Value.absent(),
    required int updatedAt,
  }) : queueJson = Value(queueJson),
       updatedAt = Value(updatedAt);
  static Insertable<PlaybackSnapshotData> custom({
    Expression<int>? id,
    Expression<String>? currentTrackId,
    Expression<int>? positionMs,
    Expression<String>? queueJson,
    Expression<String>? mode,
    Expression<int>? queueVersion,
    Expression<int>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (currentTrackId != null) 'current_track_id': currentTrackId,
      if (positionMs != null) 'position_ms': positionMs,
      if (queueJson != null) 'queue_json': queueJson,
      if (mode != null) 'mode': mode,
      if (queueVersion != null) 'queue_version': queueVersion,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  PlaybackSnapshotCompanion copyWith({
    Value<int>? id,
    Value<String?>? currentTrackId,
    Value<int>? positionMs,
    Value<String>? queueJson,
    Value<String>? mode,
    Value<int>? queueVersion,
    Value<int>? updatedAt,
  }) {
    return PlaybackSnapshotCompanion(
      id: id ?? this.id,
      currentTrackId: currentTrackId ?? this.currentTrackId,
      positionMs: positionMs ?? this.positionMs,
      queueJson: queueJson ?? this.queueJson,
      mode: mode ?? this.mode,
      queueVersion: queueVersion ?? this.queueVersion,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (currentTrackId.present) {
      map['current_track_id'] = Variable<String>(currentTrackId.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    if (queueJson.present) {
      map['queue_json'] = Variable<String>(queueJson.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (queueVersion.present) {
      map['queue_version'] = Variable<int>(queueVersion.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackSnapshotCompanion(')
          ..write('id: $id, ')
          ..write('currentTrackId: $currentTrackId, ')
          ..write('positionMs: $positionMs, ')
          ..write('queueJson: $queueJson, ')
          ..write('mode: $mode, ')
          ..write('queueVersion: $queueVersion, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class Favorites extends Table with TableInfo<Favorites, FavoritesData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Favorites(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<String> trackId = GeneratedColumn<String>(
    'track_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tracks (id)',
    ),
  );
  late final GeneratedColumn<int> addedAt = GeneratedColumn<int>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [trackId, addedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'favorites';
  @override
  Set<GeneratedColumn> get $primaryKey => {trackId};
  @override
  FavoritesData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FavoritesData(
      trackId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_id'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added_at'],
      )!,
    );
  }

  @override
  Favorites createAlias(String alias) {
    return Favorites(attachedDatabase, alias);
  }
}

class FavoritesData extends DataClass implements Insertable<FavoritesData> {
  final String trackId;
  final int addedAt;
  const FavoritesData({required this.trackId, required this.addedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['track_id'] = Variable<String>(trackId);
    map['added_at'] = Variable<int>(addedAt);
    return map;
  }

  FavoritesCompanion toCompanion(bool nullToAbsent) {
    return FavoritesCompanion(trackId: Value(trackId), addedAt: Value(addedAt));
  }

  factory FavoritesData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FavoritesData(
      trackId: serializer.fromJson<String>(json['trackId']),
      addedAt: serializer.fromJson<int>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'trackId': serializer.toJson<String>(trackId),
      'addedAt': serializer.toJson<int>(addedAt),
    };
  }

  FavoritesData copyWith({String? trackId, int? addedAt}) => FavoritesData(
    trackId: trackId ?? this.trackId,
    addedAt: addedAt ?? this.addedAt,
  );
  FavoritesData copyWithCompanion(FavoritesCompanion data) {
    return FavoritesData(
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FavoritesData(')
          ..write('trackId: $trackId, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(trackId, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FavoritesData &&
          other.trackId == this.trackId &&
          other.addedAt == this.addedAt);
}

class FavoritesCompanion extends UpdateCompanion<FavoritesData> {
  final Value<String> trackId;
  final Value<int> addedAt;
  final Value<int> rowid;
  const FavoritesCompanion({
    this.trackId = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FavoritesCompanion.insert({
    required String trackId,
    required int addedAt,
    this.rowid = const Value.absent(),
  }) : trackId = Value(trackId),
       addedAt = Value(addedAt);
  static Insertable<FavoritesData> custom({
    Expression<String>? trackId,
    Expression<int>? addedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (trackId != null) 'track_id': trackId,
      if (addedAt != null) 'added_at': addedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FavoritesCompanion copyWith({
    Value<String>? trackId,
    Value<int>? addedAt,
    Value<int>? rowid,
  }) {
    return FavoritesCompanion(
      trackId: trackId ?? this.trackId,
      addedAt: addedAt ?? this.addedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (trackId.present) {
      map['track_id'] = Variable<String>(trackId.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<int>(addedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FavoritesCompanion(')
          ..write('trackId: $trackId, ')
          ..write('addedAt: $addedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Playlists extends Table with TableInfo<Playlists, PlaylistsData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Playlists(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, createdAt, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playlists';
  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaylistsData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaylistsData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  Playlists createAlias(String alias) {
    return Playlists(attachedDatabase, alias);
  }
}

class PlaylistsData extends DataClass implements Insertable<PlaylistsData> {
  final String id;
  final String name;
  final int createdAt;
  final int updatedAt;
  const PlaylistsData({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  PlaylistsCompanion toCompanion(bool nullToAbsent) {
    return PlaylistsCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory PlaylistsData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaylistsData(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  PlaylistsData copyWith({
    String? id,
    String? name,
    int? createdAt,
    int? updatedAt,
  }) => PlaylistsData(
    id: id ?? this.id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PlaylistsData copyWithCompanion(PlaylistsCompanion data) {
    return PlaylistsData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistsData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaylistsData &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class PlaylistsCompanion extends UpdateCompanion<PlaylistsData> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const PlaylistsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlaylistsCompanion.insert({
    required String id,
    required String name,
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<PlaylistsData> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlaylistsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return PlaylistsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class PlaylistItems extends Table
    with TableInfo<PlaylistItems, PlaylistItemsData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  PlaylistItems(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> playlistId = GeneratedColumn<String>(
    'playlist_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES playlists (id)',
    ),
  );
  late final GeneratedColumn<String> trackId = GeneratedColumn<String>(
    'track_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tracks (id)',
    ),
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [itemId, playlistId, trackId, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playlist_items';
  @override
  Set<GeneratedColumn> get $primaryKey => {itemId};
  @override
  PlaylistItemsData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaylistItemsData(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      playlistId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}playlist_id'],
      )!,
      trackId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  PlaylistItems createAlias(String alias) {
    return PlaylistItems(attachedDatabase, alias);
  }
}

class PlaylistItemsData extends DataClass
    implements Insertable<PlaylistItemsData> {
  final String itemId;
  final String playlistId;
  final String trackId;
  final int position;
  const PlaylistItemsData({
    required this.itemId,
    required this.playlistId,
    required this.trackId,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['playlist_id'] = Variable<String>(playlistId);
    map['track_id'] = Variable<String>(trackId);
    map['position'] = Variable<int>(position);
    return map;
  }

  PlaylistItemsCompanion toCompanion(bool nullToAbsent) {
    return PlaylistItemsCompanion(
      itemId: Value(itemId),
      playlistId: Value(playlistId),
      trackId: Value(trackId),
      position: Value(position),
    );
  }

  factory PlaylistItemsData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaylistItemsData(
      itemId: serializer.fromJson<String>(json['itemId']),
      playlistId: serializer.fromJson<String>(json['playlistId']),
      trackId: serializer.fromJson<String>(json['trackId']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'itemId': serializer.toJson<String>(itemId),
      'playlistId': serializer.toJson<String>(playlistId),
      'trackId': serializer.toJson<String>(trackId),
      'position': serializer.toJson<int>(position),
    };
  }

  PlaylistItemsData copyWith({
    String? itemId,
    String? playlistId,
    String? trackId,
    int? position,
  }) => PlaylistItemsData(
    itemId: itemId ?? this.itemId,
    playlistId: playlistId ?? this.playlistId,
    trackId: trackId ?? this.trackId,
    position: position ?? this.position,
  );
  PlaylistItemsData copyWithCompanion(PlaylistItemsCompanion data) {
    return PlaylistItemsData(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      playlistId: data.playlistId.present
          ? data.playlistId.value
          : this.playlistId,
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistItemsData(')
          ..write('itemId: $itemId, ')
          ..write('playlistId: $playlistId, ')
          ..write('trackId: $trackId, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(itemId, playlistId, trackId, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaylistItemsData &&
          other.itemId == this.itemId &&
          other.playlistId == this.playlistId &&
          other.trackId == this.trackId &&
          other.position == this.position);
}

class PlaylistItemsCompanion extends UpdateCompanion<PlaylistItemsData> {
  final Value<String> itemId;
  final Value<String> playlistId;
  final Value<String> trackId;
  final Value<int> position;
  final Value<int> rowid;
  const PlaylistItemsCompanion({
    this.itemId = const Value.absent(),
    this.playlistId = const Value.absent(),
    this.trackId = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlaylistItemsCompanion.insert({
    required String itemId,
    required String playlistId,
    required String trackId,
    required int position,
    this.rowid = const Value.absent(),
  }) : itemId = Value(itemId),
       playlistId = Value(playlistId),
       trackId = Value(trackId),
       position = Value(position);
  static Insertable<PlaylistItemsData> custom({
    Expression<String>? itemId,
    Expression<String>? playlistId,
    Expression<String>? trackId,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (playlistId != null) 'playlist_id': playlistId,
      if (trackId != null) 'track_id': trackId,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlaylistItemsCompanion copyWith({
    Value<String>? itemId,
    Value<String>? playlistId,
    Value<String>? trackId,
    Value<int>? position,
    Value<int>? rowid,
  }) {
    return PlaylistItemsCompanion(
      itemId: itemId ?? this.itemId,
      playlistId: playlistId ?? this.playlistId,
      trackId: trackId ?? this.trackId,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (playlistId.present) {
      map['playlist_id'] = Variable<String>(playlistId.value);
    }
    if (trackId.present) {
      map['track_id'] = Variable<String>(trackId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistItemsCompanion(')
          ..write('itemId: $itemId, ')
          ..write('playlistId: $playlistId, ')
          ..write('trackId: $trackId, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class PlayHistory extends Table with TableInfo<PlayHistory, PlayHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  PlayHistory(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  late final GeneratedColumn<String> trackId = GeneratedColumn<String>(
    'track_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tracks (id)',
    ),
  );
  late final GeneratedColumn<int> playedAt = GeneratedColumn<int>(
    'played_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<int> listenedMs = GeneratedColumn<int>(
    'listened_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, trackId, playedAt, listenedMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'play_history';
  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlayHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlayHistoryData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      trackId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_id'],
      )!,
      playedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}played_at'],
      )!,
      listenedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}listened_ms'],
      )!,
    );
  }

  @override
  PlayHistory createAlias(String alias) {
    return PlayHistory(attachedDatabase, alias);
  }
}

class PlayHistoryData extends DataClass implements Insertable<PlayHistoryData> {
  final int id;
  final String trackId;
  final int playedAt;
  final int listenedMs;
  const PlayHistoryData({
    required this.id,
    required this.trackId,
    required this.playedAt,
    required this.listenedMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['track_id'] = Variable<String>(trackId);
    map['played_at'] = Variable<int>(playedAt);
    map['listened_ms'] = Variable<int>(listenedMs);
    return map;
  }

  PlayHistoryCompanion toCompanion(bool nullToAbsent) {
    return PlayHistoryCompanion(
      id: Value(id),
      trackId: Value(trackId),
      playedAt: Value(playedAt),
      listenedMs: Value(listenedMs),
    );
  }

  factory PlayHistoryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlayHistoryData(
      id: serializer.fromJson<int>(json['id']),
      trackId: serializer.fromJson<String>(json['trackId']),
      playedAt: serializer.fromJson<int>(json['playedAt']),
      listenedMs: serializer.fromJson<int>(json['listenedMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'trackId': serializer.toJson<String>(trackId),
      'playedAt': serializer.toJson<int>(playedAt),
      'listenedMs': serializer.toJson<int>(listenedMs),
    };
  }

  PlayHistoryData copyWith({
    int? id,
    String? trackId,
    int? playedAt,
    int? listenedMs,
  }) => PlayHistoryData(
    id: id ?? this.id,
    trackId: trackId ?? this.trackId,
    playedAt: playedAt ?? this.playedAt,
    listenedMs: listenedMs ?? this.listenedMs,
  );
  PlayHistoryData copyWithCompanion(PlayHistoryCompanion data) {
    return PlayHistoryData(
      id: data.id.present ? data.id.value : this.id,
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
      playedAt: data.playedAt.present ? data.playedAt.value : this.playedAt,
      listenedMs: data.listenedMs.present
          ? data.listenedMs.value
          : this.listenedMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlayHistoryData(')
          ..write('id: $id, ')
          ..write('trackId: $trackId, ')
          ..write('playedAt: $playedAt, ')
          ..write('listenedMs: $listenedMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, trackId, playedAt, listenedMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlayHistoryData &&
          other.id == this.id &&
          other.trackId == this.trackId &&
          other.playedAt == this.playedAt &&
          other.listenedMs == this.listenedMs);
}

class PlayHistoryCompanion extends UpdateCompanion<PlayHistoryData> {
  final Value<int> id;
  final Value<String> trackId;
  final Value<int> playedAt;
  final Value<int> listenedMs;
  const PlayHistoryCompanion({
    this.id = const Value.absent(),
    this.trackId = const Value.absent(),
    this.playedAt = const Value.absent(),
    this.listenedMs = const Value.absent(),
  });
  PlayHistoryCompanion.insert({
    this.id = const Value.absent(),
    required String trackId,
    required int playedAt,
    this.listenedMs = const Value.absent(),
  }) : trackId = Value(trackId),
       playedAt = Value(playedAt);
  static Insertable<PlayHistoryData> custom({
    Expression<int>? id,
    Expression<String>? trackId,
    Expression<int>? playedAt,
    Expression<int>? listenedMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (trackId != null) 'track_id': trackId,
      if (playedAt != null) 'played_at': playedAt,
      if (listenedMs != null) 'listened_ms': listenedMs,
    });
  }

  PlayHistoryCompanion copyWith({
    Value<int>? id,
    Value<String>? trackId,
    Value<int>? playedAt,
    Value<int>? listenedMs,
  }) {
    return PlayHistoryCompanion(
      id: id ?? this.id,
      trackId: trackId ?? this.trackId,
      playedAt: playedAt ?? this.playedAt,
      listenedMs: listenedMs ?? this.listenedMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (trackId.present) {
      map['track_id'] = Variable<String>(trackId.value);
    }
    if (playedAt.present) {
      map['played_at'] = Variable<int>(playedAt.value);
    }
    if (listenedMs.present) {
      map['listened_ms'] = Variable<int>(listenedMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlayHistoryCompanion(')
          ..write('id: $id, ')
          ..write('trackId: $trackId, ')
          ..write('playedAt: $playedAt, ')
          ..write('listenedMs: $listenedMs')
          ..write(')'))
        .toString();
  }
}

class GenreOverrides extends Table
    with TableInfo<GenreOverrides, GenreOverridesData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  GenreOverrides(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<String> trackId = GeneratedColumn<String>(
    'track_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tracks (id)',
    ),
  );
  late final GeneratedColumn<String> genreId = GeneratedColumn<String>(
    'genre_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES genres (id)',
    ),
  );
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [trackId, genreId, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'genre_overrides';
  @override
  Set<GeneratedColumn> get $primaryKey => {trackId, genreId};
  @override
  GenreOverridesData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GenreOverridesData(
      trackId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_id'],
      )!,
      genreId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genre_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  GenreOverrides createAlias(String alias) {
    return GenreOverrides(attachedDatabase, alias);
  }
}

class GenreOverridesData extends DataClass
    implements Insertable<GenreOverridesData> {
  final String trackId;
  final String genreId;
  final int createdAt;
  const GenreOverridesData({
    required this.trackId,
    required this.genreId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['track_id'] = Variable<String>(trackId);
    map['genre_id'] = Variable<String>(genreId);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  GenreOverridesCompanion toCompanion(bool nullToAbsent) {
    return GenreOverridesCompanion(
      trackId: Value(trackId),
      genreId: Value(genreId),
      createdAt: Value(createdAt),
    );
  }

  factory GenreOverridesData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GenreOverridesData(
      trackId: serializer.fromJson<String>(json['trackId']),
      genreId: serializer.fromJson<String>(json['genreId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'trackId': serializer.toJson<String>(trackId),
      'genreId': serializer.toJson<String>(genreId),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  GenreOverridesData copyWith({
    String? trackId,
    String? genreId,
    int? createdAt,
  }) => GenreOverridesData(
    trackId: trackId ?? this.trackId,
    genreId: genreId ?? this.genreId,
    createdAt: createdAt ?? this.createdAt,
  );
  GenreOverridesData copyWithCompanion(GenreOverridesCompanion data) {
    return GenreOverridesData(
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
      genreId: data.genreId.present ? data.genreId.value : this.genreId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GenreOverridesData(')
          ..write('trackId: $trackId, ')
          ..write('genreId: $genreId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(trackId, genreId, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GenreOverridesData &&
          other.trackId == this.trackId &&
          other.genreId == this.genreId &&
          other.createdAt == this.createdAt);
}

class GenreOverridesCompanion extends UpdateCompanion<GenreOverridesData> {
  final Value<String> trackId;
  final Value<String> genreId;
  final Value<int> createdAt;
  final Value<int> rowid;
  const GenreOverridesCompanion({
    this.trackId = const Value.absent(),
    this.genreId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GenreOverridesCompanion.insert({
    required String trackId,
    required String genreId,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : trackId = Value(trackId),
       genreId = Value(genreId),
       createdAt = Value(createdAt);
  static Insertable<GenreOverridesData> custom({
    Expression<String>? trackId,
    Expression<String>? genreId,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (trackId != null) 'track_id': trackId,
      if (genreId != null) 'genre_id': genreId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GenreOverridesCompanion copyWith({
    Value<String>? trackId,
    Value<String>? genreId,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return GenreOverridesCompanion(
      trackId: trackId ?? this.trackId,
      genreId: genreId ?? this.genreId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (trackId.present) {
      map['track_id'] = Variable<String>(trackId.value);
    }
    if (genreId.present) {
      map['genre_id'] = Variable<String>(genreId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GenreOverridesCompanion(')
          ..write('trackId: $trackId, ')
          ..write('genreId: $genreId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class GenreAliases extends Table
    with TableInfo<GenreAliases, GenreAliasesData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  GenreAliases(this.attachedDatabase, [this._alias]);
  late final GeneratedColumn<String> alias = GeneratedColumn<String>(
    'alias',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> genreId = GeneratedColumn<String>(
    'genre_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES genres (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [alias, genreId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'genre_aliases';
  @override
  Set<GeneratedColumn> get $primaryKey => {alias};
  @override
  GenreAliasesData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GenreAliasesData(
      alias: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alias'],
      )!,
      genreId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genre_id'],
      )!,
    );
  }

  @override
  GenreAliases createAlias(String alias) {
    return GenreAliases(attachedDatabase, alias);
  }
}

class GenreAliasesData extends DataClass
    implements Insertable<GenreAliasesData> {
  final String alias;
  final String genreId;
  const GenreAliasesData({required this.alias, required this.genreId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['alias'] = Variable<String>(alias);
    map['genre_id'] = Variable<String>(genreId);
    return map;
  }

  GenreAliasesCompanion toCompanion(bool nullToAbsent) {
    return GenreAliasesCompanion(alias: Value(alias), genreId: Value(genreId));
  }

  factory GenreAliasesData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GenreAliasesData(
      alias: serializer.fromJson<String>(json['alias']),
      genreId: serializer.fromJson<String>(json['genreId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'alias': serializer.toJson<String>(alias),
      'genreId': serializer.toJson<String>(genreId),
    };
  }

  GenreAliasesData copyWith({String? alias, String? genreId}) =>
      GenreAliasesData(
        alias: alias ?? this.alias,
        genreId: genreId ?? this.genreId,
      );
  GenreAliasesData copyWithCompanion(GenreAliasesCompanion data) {
    return GenreAliasesData(
      alias: data.alias.present ? data.alias.value : this.alias,
      genreId: data.genreId.present ? data.genreId.value : this.genreId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GenreAliasesData(')
          ..write('alias: $alias, ')
          ..write('genreId: $genreId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(alias, genreId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GenreAliasesData &&
          other.alias == this.alias &&
          other.genreId == this.genreId);
}

class GenreAliasesCompanion extends UpdateCompanion<GenreAliasesData> {
  final Value<String> alias;
  final Value<String> genreId;
  final Value<int> rowid;
  const GenreAliasesCompanion({
    this.alias = const Value.absent(),
    this.genreId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GenreAliasesCompanion.insert({
    required String alias,
    required String genreId,
    this.rowid = const Value.absent(),
  }) : alias = Value(alias),
       genreId = Value(genreId);
  static Insertable<GenreAliasesData> custom({
    Expression<String>? alias,
    Expression<String>? genreId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (alias != null) 'alias': alias,
      if (genreId != null) 'genre_id': genreId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GenreAliasesCompanion copyWith({
    Value<String>? alias,
    Value<String>? genreId,
    Value<int>? rowid,
  }) {
    return GenreAliasesCompanion(
      alias: alias ?? this.alias,
      genreId: genreId ?? this.genreId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (alias.present) {
      map['alias'] = Variable<String>(alias.value);
    }
    if (genreId.present) {
      map['genre_id'] = Variable<String>(genreId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GenreAliasesCompanion(')
          ..write('alias: $alias, ')
          ..write('genreId: $genreId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class DatabaseAtV7 extends GeneratedDatabase {
  DatabaseAtV7(QueryExecutor e) : super(e);
  late final SettingsEntries settingsEntries = SettingsEntries(this);
  late final Sources sources = Sources(this);
  late final AudioFiles audioFiles = AudioFiles(this);
  late final Artists artists = Artists(this);
  late final Tracks tracks = Tracks(this);
  late final Genres genres = Genres(this);
  late final TrackGenres trackGenres = TrackGenres(this);
  late final TrackGenreTags trackGenreTags = TrackGenreTags(this);
  late final ScanJobs scanJobs = ScanJobs(this);
  late final PlaybackSnapshot playbackSnapshot = PlaybackSnapshot(this);
  late final Favorites favorites = Favorites(this);
  late final Playlists playlists = Playlists(this);
  late final PlaylistItems playlistItems = PlaylistItems(this);
  late final PlayHistory playHistory = PlayHistory(this);
  late final GenreOverrides genreOverrides = GenreOverrides(this);
  late final GenreAliases genreAliases = GenreAliases(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    settingsEntries,
    sources,
    audioFiles,
    artists,
    tracks,
    genres,
    trackGenres,
    trackGenreTags,
    scanJobs,
    playbackSnapshot,
    favorites,
    playlists,
    playlistItems,
    playHistory,
    genreOverrides,
    genreAliases,
  ];
  @override
  int get schemaVersion => 7;
}
