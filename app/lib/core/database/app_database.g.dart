// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SettingsEntriesTable extends SettingsEntries
    with TableInfo<$SettingsEntriesTable, SettingsEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _schemaVersionMeta = const VerificationMeta('schemaVersion');
  @override
  late final GeneratedColumn<int> schemaVersion = GeneratedColumn<int>(
    'schema_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, schemaVersion];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingsEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('schema_version')) {
      context.handle(
        _schemaVersionMeta,
        schemaVersion.isAcceptableOrUnknown(data['schema_version']!, _schemaVersionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingsEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingsEntry(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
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
  $SettingsEntriesTable createAlias(String alias) {
    return $SettingsEntriesTable(attachedDatabase, alias);
  }
}

class SettingsEntry extends DataClass implements Insertable<SettingsEntry> {
  final String key;
  final String value;
  final int schemaVersion;
  const SettingsEntry({required this.key, required this.value, required this.schemaVersion});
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

  factory SettingsEntry.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingsEntry(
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

  SettingsEntry copyWith({String? key, String? value, int? schemaVersion}) => SettingsEntry(
    key: key ?? this.key,
    value: value ?? this.value,
    schemaVersion: schemaVersion ?? this.schemaVersion,
  );
  SettingsEntry copyWithCompanion(SettingsEntriesCompanion data) {
    return SettingsEntry(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      schemaVersion: data.schemaVersion.present ? data.schemaVersion.value : this.schemaVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingsEntry(')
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
      (other is SettingsEntry &&
          other.key == this.key &&
          other.value == this.value &&
          other.schemaVersion == this.schemaVersion);
}

class SettingsEntriesCompanion extends UpdateCompanion<SettingsEntry> {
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
  static Insertable<SettingsEntry> custom({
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

class $SourcesTable extends Sources with TableInfo<$SourcesTable, Source> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SourcesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uriMeta = const VerificationMeta('uri');
  @override
  late final GeneratedColumn<String> uri = GeneratedColumn<String>(
    'uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta('displayName');
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _grantedAtMeta = const VerificationMeta('grantedAt');
  @override
  late final GeneratedColumn<int> grantedAt = GeneratedColumn<int>(
    'granted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSeenAtMeta = const VerificationMeta('lastSeenAt');
  @override
  late final GeneratedColumn<int> lastSeenAt = GeneratedColumn<int>(
    'last_seen_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('online'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, type, uri, displayName, grantedAt, lastSeenAt, status];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sources';
  @override
  VerificationContext validateIntegrity(Insertable<Source> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('type')) {
      context.handle(_typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('uri')) {
      context.handle(_uriMeta, uri.isAcceptableOrUnknown(data['uri']!, _uriMeta));
    } else if (isInserting) {
      context.missing(_uriMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(data['display_name']!, _displayNameMeta),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('granted_at')) {
      context.handle(
        _grantedAtMeta,
        grantedAt.isAcceptableOrUnknown(data['granted_at']!, _grantedAtMeta),
      );
    }
    if (data.containsKey('last_seen_at')) {
      context.handle(
        _lastSeenAtMeta,
        lastSeenAt.isAcceptableOrUnknown(data['last_seen_at']!, _lastSeenAtMeta),
      );
    } else if (isInserting) {
      context.missing(_lastSeenAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Source map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Source(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      type: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      uri: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uri'])!,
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
  $SourcesTable createAlias(String alias) {
    return $SourcesTable(attachedDatabase, alias);
  }
}

class Source extends DataClass implements Insertable<Source> {
  final String id;
  final String type;
  final String uri;
  final String displayName;
  final int? grantedAt;
  final int lastSeenAt;
  final String status;
  const Source({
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
      grantedAt: grantedAt == null && nullToAbsent ? const Value.absent() : Value(grantedAt),
      lastSeenAt: Value(lastSeenAt),
      status: Value(status),
    );
  }

  factory Source.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Source(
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

  Source copyWith({
    String? id,
    String? type,
    String? uri,
    String? displayName,
    Value<int?> grantedAt = const Value.absent(),
    int? lastSeenAt,
    String? status,
  }) => Source(
    id: id ?? this.id,
    type: type ?? this.type,
    uri: uri ?? this.uri,
    displayName: displayName ?? this.displayName,
    grantedAt: grantedAt.present ? grantedAt.value : this.grantedAt,
    lastSeenAt: lastSeenAt ?? this.lastSeenAt,
    status: status ?? this.status,
  );
  Source copyWithCompanion(SourcesCompanion data) {
    return Source(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      uri: data.uri.present ? data.uri.value : this.uri,
      displayName: data.displayName.present ? data.displayName.value : this.displayName,
      grantedAt: data.grantedAt.present ? data.grantedAt.value : this.grantedAt,
      lastSeenAt: data.lastSeenAt.present ? data.lastSeenAt.value : this.lastSeenAt,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Source(')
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
  int get hashCode => Object.hash(id, type, uri, displayName, grantedAt, lastSeenAt, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Source &&
          other.id == this.id &&
          other.type == this.type &&
          other.uri == this.uri &&
          other.displayName == this.displayName &&
          other.grantedAt == this.grantedAt &&
          other.lastSeenAt == this.lastSeenAt &&
          other.status == this.status);
}

class SourcesCompanion extends UpdateCompanion<Source> {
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
  static Insertable<Source> custom({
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

class $ArtistsTable extends Artists with TableInfo<$ArtistsTable, Artist> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ArtistsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _normalizedNameMeta = const VerificationMeta('normalizedName');
  @override
  late final GeneratedColumn<String> normalizedName = GeneratedColumn<String>(
    'normalized_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _artworkRefMeta = const VerificationMeta('artworkRef');
  @override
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
  VerificationContext validateIntegrity(Insertable<Artist> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('normalized_name')) {
      context.handle(
        _normalizedNameMeta,
        normalizedName.isAcceptableOrUnknown(data['normalized_name']!, _normalizedNameMeta),
      );
    } else if (isInserting) {
      context.missing(_normalizedNameMeta);
    }
    if (data.containsKey('artwork_ref')) {
      context.handle(
        _artworkRefMeta,
        artworkRef.isAcceptableOrUnknown(data['artwork_ref']!, _artworkRefMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Artist map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Artist(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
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
  $ArtistsTable createAlias(String alias) {
    return $ArtistsTable(attachedDatabase, alias);
  }
}

class Artist extends DataClass implements Insertable<Artist> {
  final String id;
  final String name;
  final String normalizedName;
  final String? artworkRef;
  const Artist({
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
      artworkRef: artworkRef == null && nullToAbsent ? const Value.absent() : Value(artworkRef),
    );
  }

  factory Artist.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Artist(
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

  Artist copyWith({
    String? id,
    String? name,
    String? normalizedName,
    Value<String?> artworkRef = const Value.absent(),
  }) => Artist(
    id: id ?? this.id,
    name: name ?? this.name,
    normalizedName: normalizedName ?? this.normalizedName,
    artworkRef: artworkRef.present ? artworkRef.value : this.artworkRef,
  );
  Artist copyWithCompanion(ArtistsCompanion data) {
    return Artist(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      normalizedName: data.normalizedName.present ? data.normalizedName.value : this.normalizedName,
      artworkRef: data.artworkRef.present ? data.artworkRef.value : this.artworkRef,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Artist(')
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
      (other is Artist &&
          other.id == this.id &&
          other.name == this.name &&
          other.normalizedName == this.normalizedName &&
          other.artworkRef == this.artworkRef);
}

class ArtistsCompanion extends UpdateCompanion<Artist> {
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
  static Insertable<Artist> custom({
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

class $TracksTable extends Tracks with TableInfo<$TracksTable, TrackRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TracksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _identityKeyMeta = const VerificationMeta('identityKey');
  @override
  late final GeneratedColumn<String> identityKey = GeneratedColumn<String>(
    'identity_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _primaryFileIdMeta = const VerificationMeta('primaryFileId');
  @override
  late final GeneratedColumn<String> primaryFileId = GeneratedColumn<String>(
    'primary_file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES audio_files (id)'),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _artistIdMeta = const VerificationMeta('artistId');
  @override
  late final GeneratedColumn<String> artistId = GeneratedColumn<String>(
    'artist_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES artists (id)'),
  );
  static const VerificationMeta _albumNameMeta = const VerificationMeta('albumName');
  @override
  late final GeneratedColumn<String> albumName = GeneratedColumn<String>(
    'album_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta('durationMs');
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta('mimeType');
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _containerMeta = const VerificationMeta('container');
  @override
  late final GeneratedColumn<String> container = GeneratedColumn<String>(
    'container',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _codecMeta = const VerificationMeta('codec');
  @override
  late final GeneratedColumn<String> codec = GeneratedColumn<String>(
    'codec',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleSourceMeta = const VerificationMeta('titleSource');
  @override
  late final GeneratedColumn<String> titleSource = GeneratedColumn<String>(
    'title_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('embedded'),
  );
  static const VerificationMeta _artistSourceMeta = const VerificationMeta('artistSource');
  @override
  late final GeneratedColumn<String> artistSource = GeneratedColumn<String>(
    'artist_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('embedded'),
  );
  static const VerificationMeta _artworkRefMeta = const VerificationMeta('artworkRef');
  @override
  late final GeneratedColumn<String> artworkRef = GeneratedColumn<String>(
    'artwork_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _albumSourceMeta = const VerificationMeta('albumSource');
  @override
  late final GeneratedColumn<String> albumSource = GeneratedColumn<String>(
    'album_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('embedded'),
  );
  static const VerificationMeta _lyricsTextMeta = const VerificationMeta('lyricsText');
  @override
  late final GeneratedColumn<String> lyricsText = GeneratedColumn<String>(
    'lyrics_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lyricsSourceMeta = const VerificationMeta('lyricsSource');
  @override
  late final GeneratedColumn<String> lyricsSource = GeneratedColumn<String>(
    'lyrics_source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lyricsFileNameMeta = const VerificationMeta('lyricsFileName');
  @override
  late final GeneratedColumn<String> lyricsFileName = GeneratedColumn<String>(
    'lyrics_file_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scannedTitleMeta = const VerificationMeta('scannedTitle');
  @override
  late final GeneratedColumn<String> scannedTitle = GeneratedColumn<String>(
    'scanned_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scannedArtistNameMeta = const VerificationMeta(
    'scannedArtistName',
  );
  @override
  late final GeneratedColumn<String> scannedArtistName = GeneratedColumn<String>(
    'scanned_artist_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scannedAlbumNameMeta = const VerificationMeta('scannedAlbumName');
  @override
  late final GeneratedColumn<String> scannedAlbumName = GeneratedColumn<String>(
    'scanned_album_name',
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
    albumSource,
    lyricsText,
    lyricsSource,
    lyricsFileName,
    scannedTitle,
    scannedArtistName,
    scannedAlbumName,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tracks';
  @override
  VerificationContext validateIntegrity(Insertable<TrackRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('identity_key')) {
      context.handle(
        _identityKeyMeta,
        identityKey.isAcceptableOrUnknown(data['identity_key']!, _identityKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_identityKeyMeta);
    }
    if (data.containsKey('primary_file_id')) {
      context.handle(
        _primaryFileIdMeta,
        primaryFileId.isAcceptableOrUnknown(data['primary_file_id']!, _primaryFileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_primaryFileIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('artist_id')) {
      context.handle(
        _artistIdMeta,
        artistId.isAcceptableOrUnknown(data['artist_id']!, _artistIdMeta),
      );
    }
    if (data.containsKey('album_name')) {
      context.handle(
        _albumNameMeta,
        albumName.isAcceptableOrUnknown(data['album_name']!, _albumNameMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    }
    if (data.containsKey('container')) {
      context.handle(
        _containerMeta,
        container.isAcceptableOrUnknown(data['container']!, _containerMeta),
      );
    }
    if (data.containsKey('codec')) {
      context.handle(_codecMeta, codec.isAcceptableOrUnknown(data['codec']!, _codecMeta));
    }
    if (data.containsKey('title_source')) {
      context.handle(
        _titleSourceMeta,
        titleSource.isAcceptableOrUnknown(data['title_source']!, _titleSourceMeta),
      );
    }
    if (data.containsKey('artist_source')) {
      context.handle(
        _artistSourceMeta,
        artistSource.isAcceptableOrUnknown(data['artist_source']!, _artistSourceMeta),
      );
    }
    if (data.containsKey('artwork_ref')) {
      context.handle(
        _artworkRefMeta,
        artworkRef.isAcceptableOrUnknown(data['artwork_ref']!, _artworkRefMeta),
      );
    }
    if (data.containsKey('album_source')) {
      context.handle(
        _albumSourceMeta,
        albumSource.isAcceptableOrUnknown(data['album_source']!, _albumSourceMeta),
      );
    }
    if (data.containsKey('lyrics_text')) {
      context.handle(
        _lyricsTextMeta,
        lyricsText.isAcceptableOrUnknown(data['lyrics_text']!, _lyricsTextMeta),
      );
    }
    if (data.containsKey('lyrics_source')) {
      context.handle(
        _lyricsSourceMeta,
        lyricsSource.isAcceptableOrUnknown(data['lyrics_source']!, _lyricsSourceMeta),
      );
    }
    if (data.containsKey('lyrics_file_name')) {
      context.handle(
        _lyricsFileNameMeta,
        lyricsFileName.isAcceptableOrUnknown(data['lyrics_file_name']!, _lyricsFileNameMeta),
      );
    }
    if (data.containsKey('scanned_title')) {
      context.handle(
        _scannedTitleMeta,
        scannedTitle.isAcceptableOrUnknown(data['scanned_title']!, _scannedTitleMeta),
      );
    }
    if (data.containsKey('scanned_artist_name')) {
      context.handle(
        _scannedArtistNameMeta,
        scannedArtistName.isAcceptableOrUnknown(
          data['scanned_artist_name']!,
          _scannedArtistNameMeta,
        ),
      );
    }
    if (data.containsKey('scanned_album_name')) {
      context.handle(
        _scannedAlbumNameMeta,
        scannedAlbumName.isAcceptableOrUnknown(data['scanned_album_name']!, _scannedAlbumNameMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrackRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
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
      albumSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}album_source'],
      )!,
      lyricsText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lyrics_text'],
      ),
      lyricsSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lyrics_source'],
      ),
      lyricsFileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lyrics_file_name'],
      ),
      scannedTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scanned_title'],
      ),
      scannedArtistName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scanned_artist_name'],
      ),
      scannedAlbumName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scanned_album_name'],
      ),
    );
  }

  @override
  $TracksTable createAlias(String alias) {
    return $TracksTable(attachedDatabase, alias);
  }
}

class TrackRow extends DataClass implements Insertable<TrackRow> {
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
  final String albumSource;
  final String? lyricsText;
  final String? lyricsSource;
  final String? lyricsFileName;

  /// Latest scanned tag values (v9), updated on every rescan even while a
  /// manual edit is displayed, so edits can be reverted to the tag value.
  final String? scannedTitle;
  final String? scannedArtistName;
  final String? scannedAlbumName;
  const TrackRow({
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
    required this.albumSource,
    this.lyricsText,
    this.lyricsSource,
    this.lyricsFileName,
    this.scannedTitle,
    this.scannedArtistName,
    this.scannedAlbumName,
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
    map['album_source'] = Variable<String>(albumSource);
    if (!nullToAbsent || lyricsText != null) {
      map['lyrics_text'] = Variable<String>(lyricsText);
    }
    if (!nullToAbsent || lyricsSource != null) {
      map['lyrics_source'] = Variable<String>(lyricsSource);
    }
    if (!nullToAbsent || lyricsFileName != null) {
      map['lyrics_file_name'] = Variable<String>(lyricsFileName);
    }
    if (!nullToAbsent || scannedTitle != null) {
      map['scanned_title'] = Variable<String>(scannedTitle);
    }
    if (!nullToAbsent || scannedArtistName != null) {
      map['scanned_artist_name'] = Variable<String>(scannedArtistName);
    }
    if (!nullToAbsent || scannedAlbumName != null) {
      map['scanned_album_name'] = Variable<String>(scannedAlbumName);
    }
    return map;
  }

  TracksCompanion toCompanion(bool nullToAbsent) {
    return TracksCompanion(
      id: Value(id),
      identityKey: Value(identityKey),
      primaryFileId: Value(primaryFileId),
      title: Value(title),
      artistId: artistId == null && nullToAbsent ? const Value.absent() : Value(artistId),
      albumName: albumName == null && nullToAbsent ? const Value.absent() : Value(albumName),
      durationMs: durationMs == null && nullToAbsent ? const Value.absent() : Value(durationMs),
      mimeType: mimeType == null && nullToAbsent ? const Value.absent() : Value(mimeType),
      container: container == null && nullToAbsent ? const Value.absent() : Value(container),
      codec: codec == null && nullToAbsent ? const Value.absent() : Value(codec),
      titleSource: Value(titleSource),
      artistSource: Value(artistSource),
      artworkRef: artworkRef == null && nullToAbsent ? const Value.absent() : Value(artworkRef),
      albumSource: Value(albumSource),
      lyricsText: lyricsText == null && nullToAbsent ? const Value.absent() : Value(lyricsText),
      lyricsSource: lyricsSource == null && nullToAbsent
          ? const Value.absent()
          : Value(lyricsSource),
      lyricsFileName: lyricsFileName == null && nullToAbsent
          ? const Value.absent()
          : Value(lyricsFileName),
      scannedTitle: scannedTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(scannedTitle),
      scannedArtistName: scannedArtistName == null && nullToAbsent
          ? const Value.absent()
          : Value(scannedArtistName),
      scannedAlbumName: scannedAlbumName == null && nullToAbsent
          ? const Value.absent()
          : Value(scannedAlbumName),
    );
  }

  factory TrackRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackRow(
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
      albumSource: serializer.fromJson<String>(json['albumSource']),
      lyricsText: serializer.fromJson<String?>(json['lyricsText']),
      lyricsSource: serializer.fromJson<String?>(json['lyricsSource']),
      lyricsFileName: serializer.fromJson<String?>(json['lyricsFileName']),
      scannedTitle: serializer.fromJson<String?>(json['scannedTitle']),
      scannedArtistName: serializer.fromJson<String?>(json['scannedArtistName']),
      scannedAlbumName: serializer.fromJson<String?>(json['scannedAlbumName']),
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
      'albumSource': serializer.toJson<String>(albumSource),
      'lyricsText': serializer.toJson<String?>(lyricsText),
      'lyricsSource': serializer.toJson<String?>(lyricsSource),
      'lyricsFileName': serializer.toJson<String?>(lyricsFileName),
      'scannedTitle': serializer.toJson<String?>(scannedTitle),
      'scannedArtistName': serializer.toJson<String?>(scannedArtistName),
      'scannedAlbumName': serializer.toJson<String?>(scannedAlbumName),
    };
  }

  TrackRow copyWith({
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
    String? albumSource,
    Value<String?> lyricsText = const Value.absent(),
    Value<String?> lyricsSource = const Value.absent(),
    Value<String?> lyricsFileName = const Value.absent(),
    Value<String?> scannedTitle = const Value.absent(),
    Value<String?> scannedArtistName = const Value.absent(),
    Value<String?> scannedAlbumName = const Value.absent(),
  }) => TrackRow(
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
    albumSource: albumSource ?? this.albumSource,
    lyricsText: lyricsText.present ? lyricsText.value : this.lyricsText,
    lyricsSource: lyricsSource.present ? lyricsSource.value : this.lyricsSource,
    lyricsFileName: lyricsFileName.present ? lyricsFileName.value : this.lyricsFileName,
    scannedTitle: scannedTitle.present ? scannedTitle.value : this.scannedTitle,
    scannedArtistName: scannedArtistName.present ? scannedArtistName.value : this.scannedArtistName,
    scannedAlbumName: scannedAlbumName.present ? scannedAlbumName.value : this.scannedAlbumName,
  );
  TrackRow copyWithCompanion(TracksCompanion data) {
    return TrackRow(
      id: data.id.present ? data.id.value : this.id,
      identityKey: data.identityKey.present ? data.identityKey.value : this.identityKey,
      primaryFileId: data.primaryFileId.present ? data.primaryFileId.value : this.primaryFileId,
      title: data.title.present ? data.title.value : this.title,
      artistId: data.artistId.present ? data.artistId.value : this.artistId,
      albumName: data.albumName.present ? data.albumName.value : this.albumName,
      durationMs: data.durationMs.present ? data.durationMs.value : this.durationMs,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      container: data.container.present ? data.container.value : this.container,
      codec: data.codec.present ? data.codec.value : this.codec,
      titleSource: data.titleSource.present ? data.titleSource.value : this.titleSource,
      artistSource: data.artistSource.present ? data.artistSource.value : this.artistSource,
      artworkRef: data.artworkRef.present ? data.artworkRef.value : this.artworkRef,
      albumSource: data.albumSource.present ? data.albumSource.value : this.albumSource,
      lyricsText: data.lyricsText.present ? data.lyricsText.value : this.lyricsText,
      lyricsSource: data.lyricsSource.present ? data.lyricsSource.value : this.lyricsSource,
      lyricsFileName: data.lyricsFileName.present ? data.lyricsFileName.value : this.lyricsFileName,
      scannedTitle: data.scannedTitle.present ? data.scannedTitle.value : this.scannedTitle,
      scannedArtistName: data.scannedArtistName.present
          ? data.scannedArtistName.value
          : this.scannedArtistName,
      scannedAlbumName: data.scannedAlbumName.present
          ? data.scannedAlbumName.value
          : this.scannedAlbumName,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackRow(')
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
          ..write('albumSource: $albumSource, ')
          ..write('lyricsText: $lyricsText, ')
          ..write('lyricsSource: $lyricsSource, ')
          ..write('lyricsFileName: $lyricsFileName, ')
          ..write('scannedTitle: $scannedTitle, ')
          ..write('scannedArtistName: $scannedArtistName, ')
          ..write('scannedAlbumName: $scannedAlbumName')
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
    albumSource,
    lyricsText,
    lyricsSource,
    lyricsFileName,
    scannedTitle,
    scannedArtistName,
    scannedAlbumName,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrackRow &&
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
          other.artworkRef == this.artworkRef &&
          other.albumSource == this.albumSource &&
          other.lyricsText == this.lyricsText &&
          other.lyricsSource == this.lyricsSource &&
          other.lyricsFileName == this.lyricsFileName &&
          other.scannedTitle == this.scannedTitle &&
          other.scannedArtistName == this.scannedArtistName &&
          other.scannedAlbumName == this.scannedAlbumName);
}

class TracksCompanion extends UpdateCompanion<TrackRow> {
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
  final Value<String> albumSource;
  final Value<String?> lyricsText;
  final Value<String?> lyricsSource;
  final Value<String?> lyricsFileName;
  final Value<String?> scannedTitle;
  final Value<String?> scannedArtistName;
  final Value<String?> scannedAlbumName;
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
    this.albumSource = const Value.absent(),
    this.lyricsText = const Value.absent(),
    this.lyricsSource = const Value.absent(),
    this.lyricsFileName = const Value.absent(),
    this.scannedTitle = const Value.absent(),
    this.scannedArtistName = const Value.absent(),
    this.scannedAlbumName = const Value.absent(),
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
    this.albumSource = const Value.absent(),
    this.lyricsText = const Value.absent(),
    this.lyricsSource = const Value.absent(),
    this.lyricsFileName = const Value.absent(),
    this.scannedTitle = const Value.absent(),
    this.scannedArtistName = const Value.absent(),
    this.scannedAlbumName = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       identityKey = Value(identityKey),
       primaryFileId = Value(primaryFileId),
       title = Value(title);
  static Insertable<TrackRow> custom({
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
    Expression<String>? albumSource,
    Expression<String>? lyricsText,
    Expression<String>? lyricsSource,
    Expression<String>? lyricsFileName,
    Expression<String>? scannedTitle,
    Expression<String>? scannedArtistName,
    Expression<String>? scannedAlbumName,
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
      if (albumSource != null) 'album_source': albumSource,
      if (lyricsText != null) 'lyrics_text': lyricsText,
      if (lyricsSource != null) 'lyrics_source': lyricsSource,
      if (lyricsFileName != null) 'lyrics_file_name': lyricsFileName,
      if (scannedTitle != null) 'scanned_title': scannedTitle,
      if (scannedArtistName != null) 'scanned_artist_name': scannedArtistName,
      if (scannedAlbumName != null) 'scanned_album_name': scannedAlbumName,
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
    Value<String>? albumSource,
    Value<String?>? lyricsText,
    Value<String?>? lyricsSource,
    Value<String?>? lyricsFileName,
    Value<String?>? scannedTitle,
    Value<String?>? scannedArtistName,
    Value<String?>? scannedAlbumName,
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
      albumSource: albumSource ?? this.albumSource,
      lyricsText: lyricsText ?? this.lyricsText,
      lyricsSource: lyricsSource ?? this.lyricsSource,
      lyricsFileName: lyricsFileName ?? this.lyricsFileName,
      scannedTitle: scannedTitle ?? this.scannedTitle,
      scannedArtistName: scannedArtistName ?? this.scannedArtistName,
      scannedAlbumName: scannedAlbumName ?? this.scannedAlbumName,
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
    if (albumSource.present) {
      map['album_source'] = Variable<String>(albumSource.value);
    }
    if (lyricsText.present) {
      map['lyrics_text'] = Variable<String>(lyricsText.value);
    }
    if (lyricsSource.present) {
      map['lyrics_source'] = Variable<String>(lyricsSource.value);
    }
    if (lyricsFileName.present) {
      map['lyrics_file_name'] = Variable<String>(lyricsFileName.value);
    }
    if (scannedTitle.present) {
      map['scanned_title'] = Variable<String>(scannedTitle.value);
    }
    if (scannedArtistName.present) {
      map['scanned_artist_name'] = Variable<String>(scannedArtistName.value);
    }
    if (scannedAlbumName.present) {
      map['scanned_album_name'] = Variable<String>(scannedAlbumName.value);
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
          ..write('albumSource: $albumSource, ')
          ..write('lyricsText: $lyricsText, ')
          ..write('lyricsSource: $lyricsSource, ')
          ..write('lyricsFileName: $lyricsFileName, ')
          ..write('scannedTitle: $scannedTitle, ')
          ..write('scannedArtistName: $scannedArtistName, ')
          ..write('scannedAlbumName: $scannedAlbumName, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AudioFilesTable extends AudioFiles with TableInfo<$AudioFilesTable, AudioFile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AudioFilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceIdMeta = const VerificationMeta('sourceId');
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES sources (id)'),
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta('externalId');
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uriMeta = const VerificationMeta('uri');
  @override
  late final GeneratedColumn<String> uri = GeneratedColumn<String>(
    'uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _relativePathMeta = const VerificationMeta('relativePath');
  @override
  late final GeneratedColumn<String> relativePath = GeneratedColumn<String>(
    'relative_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta('sizeBytes');
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mtimeMsMeta = const VerificationMeta('mtimeMs');
  @override
  late final GeneratedColumn<int> mtimeMs = GeneratedColumn<int>(
    'mtime_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta('contentHash');
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _identityKeyMeta = const VerificationMeta('identityKey');
  @override
  late final GeneratedColumn<String> identityKey = GeneratedColumn<String>(
    'identity_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _availabilityMeta = const VerificationMeta('availability');
  @override
  late final GeneratedColumn<String> availability = GeneratedColumn<String>(
    'availability',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('available'),
  );
  static const VerificationMeta _trackIdMeta = const VerificationMeta('trackId');
  @override
  late final GeneratedColumn<String> trackId = GeneratedColumn<String>(
    'track_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES tracks (id)'),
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
    trackId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audio_files';
  @override
  VerificationContext validateIntegrity(
    Insertable<AudioFile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_externalIdMeta);
    }
    if (data.containsKey('uri')) {
      context.handle(_uriMeta, uri.isAcceptableOrUnknown(data['uri']!, _uriMeta));
    } else if (isInserting) {
      context.missing(_uriMeta);
    }
    if (data.containsKey('relative_path')) {
      context.handle(
        _relativePathMeta,
        relativePath.isAcceptableOrUnknown(data['relative_path']!, _relativePathMeta),
      );
    } else if (isInserting) {
      context.missing(_relativePathMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('mtime_ms')) {
      context.handle(_mtimeMsMeta, mtimeMs.isAcceptableOrUnknown(data['mtime_ms']!, _mtimeMsMeta));
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(data['content_hash']!, _contentHashMeta),
      );
    }
    if (data.containsKey('identity_key')) {
      context.handle(
        _identityKeyMeta,
        identityKey.isAcceptableOrUnknown(data['identity_key']!, _identityKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_identityKeyMeta);
    }
    if (data.containsKey('availability')) {
      context.handle(
        _availabilityMeta,
        availability.isAcceptableOrUnknown(data['availability']!, _availabilityMeta),
      );
    }
    if (data.containsKey('track_id')) {
      context.handle(_trackIdMeta, trackId.isAcceptableOrUnknown(data['track_id']!, _trackIdMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {sourceId, externalId},
  ];
  @override
  AudioFile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AudioFile(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      )!,
      uri: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uri'])!,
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
      trackId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_id'],
      ),
    );
  }

  @override
  $AudioFilesTable createAlias(String alias) {
    return $AudioFilesTable(attachedDatabase, alias);
  }
}

class AudioFile extends DataClass implements Insertable<AudioFile> {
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

  /// Owning track (v9). This link, not the content hash, is how a rescan
  /// finds the existing track for a file whose tags were edited externally.
  final String? trackId;
  const AudioFile({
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
    this.trackId,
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
    if (!nullToAbsent || trackId != null) {
      map['track_id'] = Variable<String>(trackId);
    }
    return map;
  }

  AudioFilesCompanion toCompanion(bool nullToAbsent) {
    return AudioFilesCompanion(
      id: Value(id),
      sourceId: Value(sourceId),
      externalId: Value(externalId),
      uri: Value(uri),
      relativePath: Value(relativePath),
      sizeBytes: sizeBytes == null && nullToAbsent ? const Value.absent() : Value(sizeBytes),
      mtimeMs: mtimeMs == null && nullToAbsent ? const Value.absent() : Value(mtimeMs),
      contentHash: contentHash == null && nullToAbsent ? const Value.absent() : Value(contentHash),
      identityKey: Value(identityKey),
      availability: Value(availability),
      trackId: trackId == null && nullToAbsent ? const Value.absent() : Value(trackId),
    );
  }

  factory AudioFile.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AudioFile(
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
      trackId: serializer.fromJson<String?>(json['trackId']),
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
      'trackId': serializer.toJson<String?>(trackId),
    };
  }

  AudioFile copyWith({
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
    Value<String?> trackId = const Value.absent(),
  }) => AudioFile(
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
    trackId: trackId.present ? trackId.value : this.trackId,
  );
  AudioFile copyWithCompanion(AudioFilesCompanion data) {
    return AudioFile(
      id: data.id.present ? data.id.value : this.id,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      externalId: data.externalId.present ? data.externalId.value : this.externalId,
      uri: data.uri.present ? data.uri.value : this.uri,
      relativePath: data.relativePath.present ? data.relativePath.value : this.relativePath,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      mtimeMs: data.mtimeMs.present ? data.mtimeMs.value : this.mtimeMs,
      contentHash: data.contentHash.present ? data.contentHash.value : this.contentHash,
      identityKey: data.identityKey.present ? data.identityKey.value : this.identityKey,
      availability: data.availability.present ? data.availability.value : this.availability,
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AudioFile(')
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
          ..write('trackId: $trackId')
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
    trackId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AudioFile &&
          other.id == this.id &&
          other.sourceId == this.sourceId &&
          other.externalId == this.externalId &&
          other.uri == this.uri &&
          other.relativePath == this.relativePath &&
          other.sizeBytes == this.sizeBytes &&
          other.mtimeMs == this.mtimeMs &&
          other.contentHash == this.contentHash &&
          other.identityKey == this.identityKey &&
          other.availability == this.availability &&
          other.trackId == this.trackId);
}

class AudioFilesCompanion extends UpdateCompanion<AudioFile> {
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
  final Value<String?> trackId;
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
    this.trackId = const Value.absent(),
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
    this.trackId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sourceId = Value(sourceId),
       externalId = Value(externalId),
       uri = Value(uri),
       relativePath = Value(relativePath),
       identityKey = Value(identityKey);
  static Insertable<AudioFile> custom({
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
    Expression<String>? trackId,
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
      if (trackId != null) 'track_id': trackId,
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
    Value<String?>? trackId,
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
      trackId: trackId ?? this.trackId,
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
    if (trackId.present) {
      map['track_id'] = Variable<String>(trackId.value);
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
          ..write('trackId: $trackId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GenresTable extends Genres with TableInfo<$GenresTable, Genre> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GenresTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isPresetMeta = const VerificationMeta('isPreset');
  @override
  late final GeneratedColumn<bool> isPreset = GeneratedColumn<bool>(
    'is_preset',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_preset" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, isPreset, sortOrder];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'genres';
  @override
  VerificationContext validateIntegrity(Insertable<Genre> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('is_preset')) {
      context.handle(
        _isPresetMeta,
        isPreset.isAcceptableOrUnknown(data['is_preset']!, _isPresetMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Genre map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Genre(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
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
  $GenresTable createAlias(String alias) {
    return $GenresTable(attachedDatabase, alias);
  }
}

class Genre extends DataClass implements Insertable<Genre> {
  final String id;
  final String name;
  final bool isPreset;
  final int sortOrder;
  const Genre({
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

  factory Genre.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Genre(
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

  Genre copyWith({String? id, String? name, bool? isPreset, int? sortOrder}) => Genre(
    id: id ?? this.id,
    name: name ?? this.name,
    isPreset: isPreset ?? this.isPreset,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  Genre copyWithCompanion(GenresCompanion data) {
    return Genre(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      isPreset: data.isPreset.present ? data.isPreset.value : this.isPreset,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Genre(')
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
      (other is Genre &&
          other.id == this.id &&
          other.name == this.name &&
          other.isPreset == this.isPreset &&
          other.sortOrder == this.sortOrder);
}

class GenresCompanion extends UpdateCompanion<Genre> {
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
  static Insertable<Genre> custom({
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

class $TrackGenresTable extends TrackGenres with TableInfo<$TrackGenresTable, TrackGenre> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrackGenresTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _trackIdMeta = const VerificationMeta('trackId');
  @override
  late final GeneratedColumn<String> trackId = GeneratedColumn<String>(
    'track_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES tracks (id)'),
  );
  static const VerificationMeta _genreIdMeta = const VerificationMeta('genreId');
  @override
  late final GeneratedColumn<String> genreId = GeneratedColumn<String>(
    'genre_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES genres (id)'),
  );
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rawTagValueMeta = const VerificationMeta('rawTagValue');
  @override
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
  VerificationContext validateIntegrity(
    Insertable<TrackGenre> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('track_id')) {
      context.handle(_trackIdMeta, trackId.isAcceptableOrUnknown(data['track_id']!, _trackIdMeta));
    } else if (isInserting) {
      context.missing(_trackIdMeta);
    }
    if (data.containsKey('genre_id')) {
      context.handle(_genreIdMeta, genreId.isAcceptableOrUnknown(data['genre_id']!, _genreIdMeta));
    } else if (isInserting) {
      context.missing(_genreIdMeta);
    }
    if (data.containsKey('origin')) {
      context.handle(_originMeta, origin.isAcceptableOrUnknown(data['origin']!, _originMeta));
    } else if (isInserting) {
      context.missing(_originMeta);
    }
    if (data.containsKey('raw_tag_value')) {
      context.handle(
        _rawTagValueMeta,
        rawTagValue.isAcceptableOrUnknown(data['raw_tag_value']!, _rawTagValueMeta),
      );
    } else if (isInserting) {
      context.missing(_rawTagValueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {trackId, genreId, origin};
  @override
  TrackGenre map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackGenre(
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
  $TrackGenresTable createAlias(String alias) {
    return $TrackGenresTable(attachedDatabase, alias);
  }
}

class TrackGenre extends DataClass implements Insertable<TrackGenre> {
  final String trackId;
  final String genreId;
  final String origin;
  final String rawTagValue;
  const TrackGenre({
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

  factory TrackGenre.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackGenre(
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

  TrackGenre copyWith({String? trackId, String? genreId, String? origin, String? rawTagValue}) =>
      TrackGenre(
        trackId: trackId ?? this.trackId,
        genreId: genreId ?? this.genreId,
        origin: origin ?? this.origin,
        rawTagValue: rawTagValue ?? this.rawTagValue,
      );
  TrackGenre copyWithCompanion(TrackGenresCompanion data) {
    return TrackGenre(
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
      genreId: data.genreId.present ? data.genreId.value : this.genreId,
      origin: data.origin.present ? data.origin.value : this.origin,
      rawTagValue: data.rawTagValue.present ? data.rawTagValue.value : this.rawTagValue,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackGenre(')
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
      (other is TrackGenre &&
          other.trackId == this.trackId &&
          other.genreId == this.genreId &&
          other.origin == this.origin &&
          other.rawTagValue == this.rawTagValue);
}

class TrackGenresCompanion extends UpdateCompanion<TrackGenre> {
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
  static Insertable<TrackGenre> custom({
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

class $TrackGenreTagsTable extends TrackGenreTags
    with TableInfo<$TrackGenreTagsTable, TrackGenreTag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrackGenreTagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _trackIdMeta = const VerificationMeta('trackId');
  @override
  late final GeneratedColumn<String> trackId = GeneratedColumn<String>(
    'track_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES tracks (id)'),
  );
  static const VerificationMeta _genreIdMeta = const VerificationMeta('genreId');
  @override
  late final GeneratedColumn<String> genreId = GeneratedColumn<String>(
    'genre_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES genres (id)'),
  );
  static const VerificationMeta _rawTagValueMeta = const VerificationMeta('rawTagValue');
  @override
  late final GeneratedColumn<String> rawTagValue = GeneratedColumn<String>(
    'raw_tag_value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, trackId, genreId, rawTagValue, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'track_genre_tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrackGenreTag> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('track_id')) {
      context.handle(_trackIdMeta, trackId.isAcceptableOrUnknown(data['track_id']!, _trackIdMeta));
    } else if (isInserting) {
      context.missing(_trackIdMeta);
    }
    if (data.containsKey('genre_id')) {
      context.handle(_genreIdMeta, genreId.isAcceptableOrUnknown(data['genre_id']!, _genreIdMeta));
    } else if (isInserting) {
      context.missing(_genreIdMeta);
    }
    if (data.containsKey('raw_tag_value')) {
      context.handle(
        _rawTagValueMeta,
        rawTagValue.isAcceptableOrUnknown(data['raw_tag_value']!, _rawTagValueMeta),
      );
    } else if (isInserting) {
      context.missing(_rawTagValueMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrackGenreTag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackGenreTag(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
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
  $TrackGenreTagsTable createAlias(String alias) {
    return $TrackGenreTagsTable(attachedDatabase, alias);
  }
}

class TrackGenreTag extends DataClass implements Insertable<TrackGenreTag> {
  final int id;
  final String trackId;
  final String genreId;
  final String rawTagValue;
  final int position;
  const TrackGenreTag({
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

  factory TrackGenreTag.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackGenreTag(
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

  TrackGenreTag copyWith({
    int? id,
    String? trackId,
    String? genreId,
    String? rawTagValue,
    int? position,
  }) => TrackGenreTag(
    id: id ?? this.id,
    trackId: trackId ?? this.trackId,
    genreId: genreId ?? this.genreId,
    rawTagValue: rawTagValue ?? this.rawTagValue,
    position: position ?? this.position,
  );
  TrackGenreTag copyWithCompanion(TrackGenreTagsCompanion data) {
    return TrackGenreTag(
      id: data.id.present ? data.id.value : this.id,
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
      genreId: data.genreId.present ? data.genreId.value : this.genreId,
      rawTagValue: data.rawTagValue.present ? data.rawTagValue.value : this.rawTagValue,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackGenreTag(')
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
      (other is TrackGenreTag &&
          other.id == this.id &&
          other.trackId == this.trackId &&
          other.genreId == this.genreId &&
          other.rawTagValue == this.rawTagValue &&
          other.position == this.position);
}

class TrackGenreTagsCompanion extends UpdateCompanion<TrackGenreTag> {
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
  static Insertable<TrackGenreTag> custom({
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

class $ScanJobsTable extends ScanJobs with TableInfo<$ScanJobsTable, ScanJob> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScanJobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceIdMeta = const VerificationMeta('sourceId');
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES sources (id)'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _processedCountMeta = const VerificationMeta('processedCount');
  @override
  late final GeneratedColumn<int> processedCount = GeneratedColumn<int>(
    'processed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalCountMeta = const VerificationMeta('totalCount');
  @override
  late final GeneratedColumn<int> totalCount = GeneratedColumn<int>(
    'total_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _errorSummaryMeta = const VerificationMeta('errorSummary');
  @override
  late final GeneratedColumn<String> errorSummary = GeneratedColumn<String>(
    'error_summary',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta('finishedAt');
  @override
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
  VerificationContext validateIntegrity(Insertable<ScanJob> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('processed_count')) {
      context.handle(
        _processedCountMeta,
        processedCount.isAcceptableOrUnknown(data['processed_count']!, _processedCountMeta),
      );
    }
    if (data.containsKey('total_count')) {
      context.handle(
        _totalCountMeta,
        totalCount.isAcceptableOrUnknown(data['total_count']!, _totalCountMeta),
      );
    }
    if (data.containsKey('error_summary')) {
      context.handle(
        _errorSummaryMeta,
        errorSummary.isAcceptableOrUnknown(data['error_summary']!, _errorSummaryMeta),
      );
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScanJob map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScanJob(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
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
  $ScanJobsTable createAlias(String alias) {
    return $ScanJobsTable(attachedDatabase, alias);
  }
}

class ScanJob extends DataClass implements Insertable<ScanJob> {
  final String id;
  final String? sourceId;
  final String status;
  final int processedCount;
  final int? totalCount;
  final String? errorSummary;
  final int startedAt;
  final int? finishedAt;
  const ScanJob({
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
      sourceId: sourceId == null && nullToAbsent ? const Value.absent() : Value(sourceId),
      status: Value(status),
      processedCount: Value(processedCount),
      totalCount: totalCount == null && nullToAbsent ? const Value.absent() : Value(totalCount),
      errorSummary: errorSummary == null && nullToAbsent
          ? const Value.absent()
          : Value(errorSummary),
      startedAt: Value(startedAt),
      finishedAt: finishedAt == null && nullToAbsent ? const Value.absent() : Value(finishedAt),
    );
  }

  factory ScanJob.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScanJob(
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

  ScanJob copyWith({
    String? id,
    Value<String?> sourceId = const Value.absent(),
    String? status,
    int? processedCount,
    Value<int?> totalCount = const Value.absent(),
    Value<String?> errorSummary = const Value.absent(),
    int? startedAt,
    Value<int?> finishedAt = const Value.absent(),
  }) => ScanJob(
    id: id ?? this.id,
    sourceId: sourceId.present ? sourceId.value : this.sourceId,
    status: status ?? this.status,
    processedCount: processedCount ?? this.processedCount,
    totalCount: totalCount.present ? totalCount.value : this.totalCount,
    errorSummary: errorSummary.present ? errorSummary.value : this.errorSummary,
    startedAt: startedAt ?? this.startedAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
  );
  ScanJob copyWithCompanion(ScanJobsCompanion data) {
    return ScanJob(
      id: data.id.present ? data.id.value : this.id,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      status: data.status.present ? data.status.value : this.status,
      processedCount: data.processedCount.present ? data.processedCount.value : this.processedCount,
      totalCount: data.totalCount.present ? data.totalCount.value : this.totalCount,
      errorSummary: data.errorSummary.present ? data.errorSummary.value : this.errorSummary,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      finishedAt: data.finishedAt.present ? data.finishedAt.value : this.finishedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScanJob(')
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
      (other is ScanJob &&
          other.id == this.id &&
          other.sourceId == this.sourceId &&
          other.status == this.status &&
          other.processedCount == this.processedCount &&
          other.totalCount == this.totalCount &&
          other.errorSummary == this.errorSummary &&
          other.startedAt == this.startedAt &&
          other.finishedAt == this.finishedAt);
}

class ScanJobsCompanion extends UpdateCompanion<ScanJob> {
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
  static Insertable<ScanJob> custom({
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

class $PlaybackSnapshotsTable extends PlaybackSnapshots
    with TableInfo<$PlaybackSnapshotsTable, PlaybackSnapshotRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaybackSnapshotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currentTrackIdMeta = const VerificationMeta('currentTrackId');
  @override
  late final GeneratedColumn<String> currentTrackId = GeneratedColumn<String>(
    'current_track_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES tracks (id)'),
  );
  static const VerificationMeta _positionMsMeta = const VerificationMeta('positionMs');
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
    'position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _queueJsonMeta = const VerificationMeta('queueJson');
  @override
  late final GeneratedColumn<String> queueJson = GeneratedColumn<String>(
    'queue_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('sequence'),
  );
  static const VerificationMeta _queueVersionMeta = const VerificationMeta('queueVersion');
  @override
  late final GeneratedColumn<int> queueVersion = GeneratedColumn<int>(
    'queue_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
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
  VerificationContext validateIntegrity(
    Insertable<PlaybackSnapshotRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('current_track_id')) {
      context.handle(
        _currentTrackIdMeta,
        currentTrackId.isAcceptableOrUnknown(data['current_track_id']!, _currentTrackIdMeta),
      );
    }
    if (data.containsKey('position_ms')) {
      context.handle(
        _positionMsMeta,
        positionMs.isAcceptableOrUnknown(data['position_ms']!, _positionMsMeta),
      );
    }
    if (data.containsKey('queue_json')) {
      context.handle(
        _queueJsonMeta,
        queueJson.isAcceptableOrUnknown(data['queue_json']!, _queueJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_queueJsonMeta);
    }
    if (data.containsKey('mode')) {
      context.handle(_modeMeta, mode.isAcceptableOrUnknown(data['mode']!, _modeMeta));
    }
    if (data.containsKey('queue_version')) {
      context.handle(
        _queueVersionMeta,
        queueVersion.isAcceptableOrUnknown(data['queue_version']!, _queueVersionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaybackSnapshotRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaybackSnapshotRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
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
      mode: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}mode'])!,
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
  $PlaybackSnapshotsTable createAlias(String alias) {
    return $PlaybackSnapshotsTable(attachedDatabase, alias);
  }
}

class PlaybackSnapshotRow extends DataClass implements Insertable<PlaybackSnapshotRow> {
  final int id;
  final String? currentTrackId;
  final int positionMs;
  final String queueJson;
  final String mode;
  final int queueVersion;
  final int updatedAt;
  const PlaybackSnapshotRow({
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

  PlaybackSnapshotsCompanion toCompanion(bool nullToAbsent) {
    return PlaybackSnapshotsCompanion(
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

  factory PlaybackSnapshotRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaybackSnapshotRow(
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

  PlaybackSnapshotRow copyWith({
    int? id,
    Value<String?> currentTrackId = const Value.absent(),
    int? positionMs,
    String? queueJson,
    String? mode,
    int? queueVersion,
    int? updatedAt,
  }) => PlaybackSnapshotRow(
    id: id ?? this.id,
    currentTrackId: currentTrackId.present ? currentTrackId.value : this.currentTrackId,
    positionMs: positionMs ?? this.positionMs,
    queueJson: queueJson ?? this.queueJson,
    mode: mode ?? this.mode,
    queueVersion: queueVersion ?? this.queueVersion,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PlaybackSnapshotRow copyWithCompanion(PlaybackSnapshotsCompanion data) {
    return PlaybackSnapshotRow(
      id: data.id.present ? data.id.value : this.id,
      currentTrackId: data.currentTrackId.present ? data.currentTrackId.value : this.currentTrackId,
      positionMs: data.positionMs.present ? data.positionMs.value : this.positionMs,
      queueJson: data.queueJson.present ? data.queueJson.value : this.queueJson,
      mode: data.mode.present ? data.mode.value : this.mode,
      queueVersion: data.queueVersion.present ? data.queueVersion.value : this.queueVersion,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackSnapshotRow(')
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
  int get hashCode =>
      Object.hash(id, currentTrackId, positionMs, queueJson, mode, queueVersion, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaybackSnapshotRow &&
          other.id == this.id &&
          other.currentTrackId == this.currentTrackId &&
          other.positionMs == this.positionMs &&
          other.queueJson == this.queueJson &&
          other.mode == this.mode &&
          other.queueVersion == this.queueVersion &&
          other.updatedAt == this.updatedAt);
}

class PlaybackSnapshotsCompanion extends UpdateCompanion<PlaybackSnapshotRow> {
  final Value<int> id;
  final Value<String?> currentTrackId;
  final Value<int> positionMs;
  final Value<String> queueJson;
  final Value<String> mode;
  final Value<int> queueVersion;
  final Value<int> updatedAt;
  const PlaybackSnapshotsCompanion({
    this.id = const Value.absent(),
    this.currentTrackId = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.queueJson = const Value.absent(),
    this.mode = const Value.absent(),
    this.queueVersion = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  PlaybackSnapshotsCompanion.insert({
    this.id = const Value.absent(),
    this.currentTrackId = const Value.absent(),
    this.positionMs = const Value.absent(),
    required String queueJson,
    this.mode = const Value.absent(),
    this.queueVersion = const Value.absent(),
    required int updatedAt,
  }) : queueJson = Value(queueJson),
       updatedAt = Value(updatedAt);
  static Insertable<PlaybackSnapshotRow> custom({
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

  PlaybackSnapshotsCompanion copyWith({
    Value<int>? id,
    Value<String?>? currentTrackId,
    Value<int>? positionMs,
    Value<String>? queueJson,
    Value<String>? mode,
    Value<int>? queueVersion,
    Value<int>? updatedAt,
  }) {
    return PlaybackSnapshotsCompanion(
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
    return (StringBuffer('PlaybackSnapshotsCompanion(')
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

class $FavoritesTable extends Favorites with TableInfo<$FavoritesTable, Favorite> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FavoritesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _trackIdMeta = const VerificationMeta('trackId');
  @override
  late final GeneratedColumn<String> trackId = GeneratedColumn<String>(
    'track_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES tracks (id)'),
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta('addedAt');
  @override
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
  VerificationContext validateIntegrity(Insertable<Favorite> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('track_id')) {
      context.handle(_trackIdMeta, trackId.isAcceptableOrUnknown(data['track_id']!, _trackIdMeta));
    } else if (isInserting) {
      context.missing(_trackIdMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(_addedAtMeta, addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta));
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {trackId};
  @override
  Favorite map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Favorite(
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
  $FavoritesTable createAlias(String alias) {
    return $FavoritesTable(attachedDatabase, alias);
  }
}

class Favorite extends DataClass implements Insertable<Favorite> {
  final String trackId;
  final int addedAt;
  const Favorite({required this.trackId, required this.addedAt});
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

  factory Favorite.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Favorite(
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

  Favorite copyWith({String? trackId, int? addedAt}) =>
      Favorite(trackId: trackId ?? this.trackId, addedAt: addedAt ?? this.addedAt);
  Favorite copyWithCompanion(FavoritesCompanion data) {
    return Favorite(
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Favorite(')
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
      (other is Favorite && other.trackId == this.trackId && other.addedAt == this.addedAt);
}

class FavoritesCompanion extends UpdateCompanion<Favorite> {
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
  static Insertable<Favorite> custom({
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

  FavoritesCompanion copyWith({Value<String>? trackId, Value<int>? addedAt, Value<int>? rowid}) {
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

class $PlaylistsTable extends Playlists with TableInfo<$PlaylistsTable, Playlist> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaylistsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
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
  VerificationContext validateIntegrity(Insertable<Playlist> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Playlist map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Playlist(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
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
  $PlaylistsTable createAlias(String alias) {
    return $PlaylistsTable(attachedDatabase, alias);
  }
}

class Playlist extends DataClass implements Insertable<Playlist> {
  final String id;
  final String name;
  final int createdAt;
  final int updatedAt;
  const Playlist({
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

  factory Playlist.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Playlist(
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

  Playlist copyWith({String? id, String? name, int? createdAt, int? updatedAt}) => Playlist(
    id: id ?? this.id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Playlist copyWithCompanion(PlaylistsCompanion data) {
    return Playlist(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Playlist(')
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
      (other is Playlist &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class PlaylistsCompanion extends UpdateCompanion<Playlist> {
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
  static Insertable<Playlist> custom({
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

class $PlaylistItemsTable extends PlaylistItems with TableInfo<$PlaylistItemsTable, PlaylistItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaylistItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _playlistIdMeta = const VerificationMeta('playlistId');
  @override
  late final GeneratedColumn<String> playlistId = GeneratedColumn<String>(
    'playlist_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES playlists (id)'),
  );
  static const VerificationMeta _trackIdMeta = const VerificationMeta('trackId');
  @override
  late final GeneratedColumn<String> trackId = GeneratedColumn<String>(
    'track_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES tracks (id)'),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta('position');
  @override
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
  VerificationContext validateIntegrity(
    Insertable<PlaylistItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta, itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('playlist_id')) {
      context.handle(
        _playlistIdMeta,
        playlistId.isAcceptableOrUnknown(data['playlist_id']!, _playlistIdMeta),
      );
    } else if (isInserting) {
      context.missing(_playlistIdMeta);
    }
    if (data.containsKey('track_id')) {
      context.handle(_trackIdMeta, trackId.isAcceptableOrUnknown(data['track_id']!, _trackIdMeta));
    } else if (isInserting) {
      context.missing(_trackIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId};
  @override
  PlaylistItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaylistItem(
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
  $PlaylistItemsTable createAlias(String alias) {
    return $PlaylistItemsTable(attachedDatabase, alias);
  }
}

class PlaylistItem extends DataClass implements Insertable<PlaylistItem> {
  final String itemId;
  final String playlistId;
  final String trackId;
  final int position;
  const PlaylistItem({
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

  factory PlaylistItem.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaylistItem(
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

  PlaylistItem copyWith({String? itemId, String? playlistId, String? trackId, int? position}) =>
      PlaylistItem(
        itemId: itemId ?? this.itemId,
        playlistId: playlistId ?? this.playlistId,
        trackId: trackId ?? this.trackId,
        position: position ?? this.position,
      );
  PlaylistItem copyWithCompanion(PlaylistItemsCompanion data) {
    return PlaylistItem(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      playlistId: data.playlistId.present ? data.playlistId.value : this.playlistId,
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistItem(')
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
      (other is PlaylistItem &&
          other.itemId == this.itemId &&
          other.playlistId == this.playlistId &&
          other.trackId == this.trackId &&
          other.position == this.position);
}

class PlaylistItemsCompanion extends UpdateCompanion<PlaylistItem> {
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
  static Insertable<PlaylistItem> custom({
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

class $PlayHistoryTable extends PlayHistory with TableInfo<$PlayHistoryTable, PlayHistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlayHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _trackIdMeta = const VerificationMeta('trackId');
  @override
  late final GeneratedColumn<String> trackId = GeneratedColumn<String>(
    'track_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES tracks (id)'),
  );
  static const VerificationMeta _playedAtMeta = const VerificationMeta('playedAt');
  @override
  late final GeneratedColumn<int> playedAt = GeneratedColumn<int>(
    'played_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _listenedMsMeta = const VerificationMeta('listenedMs');
  @override
  late final GeneratedColumn<int> listenedMs = GeneratedColumn<int>(
    'listened_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [id, trackId, playedAt, listenedMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'play_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlayHistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('track_id')) {
      context.handle(_trackIdMeta, trackId.isAcceptableOrUnknown(data['track_id']!, _trackIdMeta));
    } else if (isInserting) {
      context.missing(_trackIdMeta);
    }
    if (data.containsKey('played_at')) {
      context.handle(
        _playedAtMeta,
        playedAt.isAcceptableOrUnknown(data['played_at']!, _playedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_playedAtMeta);
    }
    if (data.containsKey('listened_ms')) {
      context.handle(
        _listenedMsMeta,
        listenedMs.isAcceptableOrUnknown(data['listened_ms']!, _listenedMsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlayHistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlayHistoryRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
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
  $PlayHistoryTable createAlias(String alias) {
    return $PlayHistoryTable(attachedDatabase, alias);
  }
}

class PlayHistoryRow extends DataClass implements Insertable<PlayHistoryRow> {
  final int id;
  final String trackId;
  final int playedAt;
  final int listenedMs;
  const PlayHistoryRow({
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

  factory PlayHistoryRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlayHistoryRow(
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

  PlayHistoryRow copyWith({int? id, String? trackId, int? playedAt, int? listenedMs}) =>
      PlayHistoryRow(
        id: id ?? this.id,
        trackId: trackId ?? this.trackId,
        playedAt: playedAt ?? this.playedAt,
        listenedMs: listenedMs ?? this.listenedMs,
      );
  PlayHistoryRow copyWithCompanion(PlayHistoryCompanion data) {
    return PlayHistoryRow(
      id: data.id.present ? data.id.value : this.id,
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
      playedAt: data.playedAt.present ? data.playedAt.value : this.playedAt,
      listenedMs: data.listenedMs.present ? data.listenedMs.value : this.listenedMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlayHistoryRow(')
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
      (other is PlayHistoryRow &&
          other.id == this.id &&
          other.trackId == this.trackId &&
          other.playedAt == this.playedAt &&
          other.listenedMs == this.listenedMs);
}

class PlayHistoryCompanion extends UpdateCompanion<PlayHistoryRow> {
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
  static Insertable<PlayHistoryRow> custom({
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

class $GenreOverridesTable extends GenreOverrides
    with TableInfo<$GenreOverridesTable, GenreOverride> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GenreOverridesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _trackIdMeta = const VerificationMeta('trackId');
  @override
  late final GeneratedColumn<String> trackId = GeneratedColumn<String>(
    'track_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES tracks (id)'),
  );
  static const VerificationMeta _genreIdMeta = const VerificationMeta('genreId');
  @override
  late final GeneratedColumn<String> genreId = GeneratedColumn<String>(
    'genre_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES genres (id)'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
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
  VerificationContext validateIntegrity(
    Insertable<GenreOverride> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('track_id')) {
      context.handle(_trackIdMeta, trackId.isAcceptableOrUnknown(data['track_id']!, _trackIdMeta));
    } else if (isInserting) {
      context.missing(_trackIdMeta);
    }
    if (data.containsKey('genre_id')) {
      context.handle(_genreIdMeta, genreId.isAcceptableOrUnknown(data['genre_id']!, _genreIdMeta));
    } else if (isInserting) {
      context.missing(_genreIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {trackId, genreId};
  @override
  GenreOverride map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GenreOverride(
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
  $GenreOverridesTable createAlias(String alias) {
    return $GenreOverridesTable(attachedDatabase, alias);
  }
}

class GenreOverride extends DataClass implements Insertable<GenreOverride> {
  final String trackId;
  final String genreId;
  final int createdAt;
  const GenreOverride({required this.trackId, required this.genreId, required this.createdAt});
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

  factory GenreOverride.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GenreOverride(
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

  GenreOverride copyWith({String? trackId, String? genreId, int? createdAt}) => GenreOverride(
    trackId: trackId ?? this.trackId,
    genreId: genreId ?? this.genreId,
    createdAt: createdAt ?? this.createdAt,
  );
  GenreOverride copyWithCompanion(GenreOverridesCompanion data) {
    return GenreOverride(
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
      genreId: data.genreId.present ? data.genreId.value : this.genreId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GenreOverride(')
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
      (other is GenreOverride &&
          other.trackId == this.trackId &&
          other.genreId == this.genreId &&
          other.createdAt == this.createdAt);
}

class GenreOverridesCompanion extends UpdateCompanion<GenreOverride> {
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
  static Insertable<GenreOverride> custom({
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

class $GenreAliasesTable extends GenreAliases with TableInfo<$GenreAliasesTable, GenreAliase> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GenreAliasesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _aliasMeta = const VerificationMeta('alias');
  @override
  late final GeneratedColumn<String> alias = GeneratedColumn<String>(
    'alias',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _genreIdMeta = const VerificationMeta('genreId');
  @override
  late final GeneratedColumn<String> genreId = GeneratedColumn<String>(
    'genre_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES genres (id)'),
  );
  @override
  List<GeneratedColumn> get $columns => [alias, genreId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'genre_aliases';
  @override
  VerificationContext validateIntegrity(
    Insertable<GenreAliase> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('alias')) {
      context.handle(_aliasMeta, alias.isAcceptableOrUnknown(data['alias']!, _aliasMeta));
    } else if (isInserting) {
      context.missing(_aliasMeta);
    }
    if (data.containsKey('genre_id')) {
      context.handle(_genreIdMeta, genreId.isAcceptableOrUnknown(data['genre_id']!, _genreIdMeta));
    } else if (isInserting) {
      context.missing(_genreIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {alias};
  @override
  GenreAliase map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GenreAliase(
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
  $GenreAliasesTable createAlias(String alias) {
    return $GenreAliasesTable(attachedDatabase, alias);
  }
}

class GenreAliase extends DataClass implements Insertable<GenreAliase> {
  final String alias;
  final String genreId;
  const GenreAliase({required this.alias, required this.genreId});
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

  factory GenreAliase.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GenreAliase(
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

  GenreAliase copyWith({String? alias, String? genreId}) =>
      GenreAliase(alias: alias ?? this.alias, genreId: genreId ?? this.genreId);
  GenreAliase copyWithCompanion(GenreAliasesCompanion data) {
    return GenreAliase(
      alias: data.alias.present ? data.alias.value : this.alias,
      genreId: data.genreId.present ? data.genreId.value : this.genreId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GenreAliase(')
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
      (other is GenreAliase && other.alias == this.alias && other.genreId == this.genreId);
}

class GenreAliasesCompanion extends UpdateCompanion<GenreAliase> {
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
  static Insertable<GenreAliase> custom({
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

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SettingsEntriesTable settingsEntries = $SettingsEntriesTable(this);
  late final $SourcesTable sources = $SourcesTable(this);
  late final $ArtistsTable artists = $ArtistsTable(this);
  late final $TracksTable tracks = $TracksTable(this);
  late final $AudioFilesTable audioFiles = $AudioFilesTable(this);
  late final $GenresTable genres = $GenresTable(this);
  late final $TrackGenresTable trackGenres = $TrackGenresTable(this);
  late final $TrackGenreTagsTable trackGenreTags = $TrackGenreTagsTable(this);
  late final $ScanJobsTable scanJobs = $ScanJobsTable(this);
  late final $PlaybackSnapshotsTable playbackSnapshots = $PlaybackSnapshotsTable(this);
  late final $FavoritesTable favorites = $FavoritesTable(this);
  late final $PlaylistsTable playlists = $PlaylistsTable(this);
  late final $PlaylistItemsTable playlistItems = $PlaylistItemsTable(this);
  late final $PlayHistoryTable playHistory = $PlayHistoryTable(this);
  late final $GenreOverridesTable genreOverrides = $GenreOverridesTable(this);
  late final $GenreAliasesTable genreAliases = $GenreAliasesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    settingsEntries,
    sources,
    artists,
    tracks,
    audioFiles,
    genres,
    trackGenres,
    trackGenreTags,
    scanJobs,
    playbackSnapshots,
    favorites,
    playlists,
    playlistItems,
    playHistory,
    genreOverrides,
    genreAliases,
  ];
}

typedef $$SettingsEntriesTableCreateCompanionBuilder = SettingsEntriesCompanion Function({
  required String key,
  required String value,
  Value<int> schemaVersion,
  Value<int> rowid,
});
typedef $$SettingsEntriesTableUpdateCompanionBuilder = SettingsEntriesCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> schemaVersion,
  Value<int> rowid,
});

class $$SettingsEntriesTableFilterComposer extends Composer<_$AppDatabase, $SettingsEntriesTable> {
  $$SettingsEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get schemaVersion =>
      $composableBuilder(column: $table.schemaVersion, builder: (column) => ColumnFilters(column));
}

class $$SettingsEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsEntriesTable> {
  $$SettingsEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsEntriesTable> {
  $$SettingsEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<int> get schemaVersion =>
      $composableBuilder(column: $table.schemaVersion, builder: (column) => column);
}

class $$SettingsEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsEntriesTable,
          SettingsEntry,
          $$SettingsEntriesTableFilterComposer,
          $$SettingsEntriesTableOrderingComposer,
          $$SettingsEntriesTableAnnotationComposer,
          $$SettingsEntriesTableCreateCompanionBuilder,
          $$SettingsEntriesTableUpdateCompanionBuilder,
          (SettingsEntry, BaseReferences<_$AppDatabase, $SettingsEntriesTable, SettingsEntry>),
          SettingsEntry,
          PrefetchHooks Function()
        > {
  $$SettingsEntriesTableTableManager(_$AppDatabase db, $SettingsEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> schemaVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettingsEntriesCompanion(
                key: key,
                value: value,
                schemaVersion: schemaVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> schemaVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettingsEntriesCompanion.insert(
                key: key,
                value: value,
                schemaVersion: schemaVersion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsEntriesTable, SettingsEntry>(table),
                  BaseReferences<_$AppDatabase, $SettingsEntriesTable, SettingsEntry>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsEntriesTable,
      SettingsEntry,
      $$SettingsEntriesTableFilterComposer,
      $$SettingsEntriesTableOrderingComposer,
      $$SettingsEntriesTableAnnotationComposer,
      $$SettingsEntriesTableCreateCompanionBuilder,
      $$SettingsEntriesTableUpdateCompanionBuilder,
      (SettingsEntry, BaseReferences<_$AppDatabase, $SettingsEntriesTable, SettingsEntry>),
      SettingsEntry,
      PrefetchHooks Function()
    >;
typedef $$SourcesTableCreateCompanionBuilder = SourcesCompanion Function({
  required String id,
  required String type,
  required String uri,
  required String displayName,
  Value<int?> grantedAt,
  required int lastSeenAt,
  Value<String> status,
  Value<int> rowid,
});
typedef $$SourcesTableUpdateCompanionBuilder = SourcesCompanion Function({
  Value<String> id,
  Value<String> type,
  Value<String> uri,
  Value<String> displayName,
  Value<int?> grantedAt,
  Value<int> lastSeenAt,
  Value<String> status,
  Value<int> rowid,
});

final class $$SourcesTableReferences extends BaseReferences<_$AppDatabase, $SourcesTable, Source> {
  $$SourcesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$AudioFilesTable, List<AudioFile>> _audioFilesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.audioFiles,
    aliasName: 'sources__id__audio_files__source_id',
  );

  $$AudioFilesTableProcessedTableManager get audioFilesRefs {
    final manager = $$AudioFilesTableTableManager(
      $_db,
      $_db.audioFiles,
    ).filter((f) => f.sourceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_audioFilesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ScanJobsTable, List<ScanJob>> _scanJobsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.scanJobs, aliasName: 'sources__id__scan_jobs__source_id');

  $$ScanJobsTableProcessedTableManager get scanJobsRefs {
    final manager = $$ScanJobsTableTableManager(
      $_db,
      $_db.scanJobs,
    ).filter((f) => f.sourceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_scanJobsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$SourcesTableFilterComposer extends Composer<_$AppDatabase, $SourcesTable> {
  $$SourcesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uri =>
      $composableBuilder(column: $table.uri, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get displayName =>
      $composableBuilder(column: $table.displayName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get grantedAt =>
      $composableBuilder(column: $table.grantedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastSeenAt =>
      $composableBuilder(column: $table.lastSeenAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  Expression<bool> audioFilesRefs(Expression<bool> Function($$AudioFilesTableFilterComposer f) f) {
    final $$AudioFilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.audioFiles,
      getReferencedColumn: (t) => t.sourceId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AudioFilesTableFilterComposer(
            $db: $db,
            $table: $db.audioFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> scanJobsRefs(Expression<bool> Function($$ScanJobsTableFilterComposer f) f) {
    final $$ScanJobsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.scanJobs,
      getReferencedColumn: (t) => t.sourceId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ScanJobsTableFilterComposer(
            $db: $db,
            $table: $db.scanJobs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SourcesTableOrderingComposer extends Composer<_$AppDatabase, $SourcesTable> {
  $$SourcesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uri =>
      $composableBuilder(column: $table.uri, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get displayName =>
      $composableBuilder(column: $table.displayName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get grantedAt =>
      $composableBuilder(column: $table.grantedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastSeenAt =>
      $composableBuilder(column: $table.lastSeenAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));
}

class $$SourcesTableAnnotationComposer extends Composer<_$AppDatabase, $SourcesTable> {
  $$SourcesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get uri =>
      $composableBuilder(column: $table.uri, builder: (column) => column);

  GeneratedColumn<String> get displayName =>
      $composableBuilder(column: $table.displayName, builder: (column) => column);

  GeneratedColumn<int> get grantedAt =>
      $composableBuilder(column: $table.grantedAt, builder: (column) => column);

  GeneratedColumn<int> get lastSeenAt =>
      $composableBuilder(column: $table.lastSeenAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  Expression<T> audioFilesRefs<T extends Object>(
    Expression<T> Function($$AudioFilesTableAnnotationComposer a) f,
  ) {
    final $$AudioFilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.audioFiles,
      getReferencedColumn: (t) => t.sourceId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AudioFilesTableAnnotationComposer(
            $db: $db,
            $table: $db.audioFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> scanJobsRefs<T extends Object>(
    Expression<T> Function($$ScanJobsTableAnnotationComposer a) f,
  ) {
    final $$ScanJobsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.scanJobs,
      getReferencedColumn: (t) => t.sourceId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ScanJobsTableAnnotationComposer(
            $db: $db,
            $table: $db.scanJobs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SourcesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SourcesTable,
          Source,
          $$SourcesTableFilterComposer,
          $$SourcesTableOrderingComposer,
          $$SourcesTableAnnotationComposer,
          $$SourcesTableCreateCompanionBuilder,
          $$SourcesTableUpdateCompanionBuilder,
          (Source, $$SourcesTableReferences),
          Source,
          PrefetchHooks Function({bool audioFilesRefs, bool scanJobsRefs})
        > {
  $$SourcesTableTableManager(_$AppDatabase db, $SourcesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SourcesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SourcesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SourcesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> uri = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<int?> grantedAt = const Value.absent(),
                Value<int> lastSeenAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SourcesCompanion(
                id: id,
                type: type,
                uri: uri,
                displayName: displayName,
                grantedAt: grantedAt,
                lastSeenAt: lastSeenAt,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String type,
                required String uri,
                required String displayName,
                Value<int?> grantedAt = const Value.absent(),
                required int lastSeenAt,
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SourcesCompanion.insert(
                id: id,
                type: type,
                uri: uri,
                displayName: displayName,
                grantedAt: grantedAt,
                lastSeenAt: lastSeenAt,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SourcesTable, Source>(table),
                  $$SourcesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({audioFilesRefs = false, scanJobsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (audioFilesRefs) db.audioFiles,
                if (scanJobsRefs) db.scanJobs,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (audioFilesRefs)
                    await $_getPrefetchedDataByColumns<
                      Source,
                      $SourcesTable,
                      AudioFile,
                      $AudioFilesTable
                    >(
                      currentTable: table,
                      referencedTable: $$SourcesTableReferences._audioFilesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$SourcesTableReferences(db, table, p0).audioFilesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'source_id',
                      typedResults: items,
                    ),
                  if (scanJobsRefs)
                    await $_getPrefetchedDataByColumns<
                      Source,
                      $SourcesTable,
                      ScanJob,
                      $ScanJobsTable
                    >(
                      currentTable: table,
                      referencedTable: $$SourcesTableReferences._scanJobsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$SourcesTableReferences(db, table, p0).scanJobsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'source_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SourcesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SourcesTable,
      Source,
      $$SourcesTableFilterComposer,
      $$SourcesTableOrderingComposer,
      $$SourcesTableAnnotationComposer,
      $$SourcesTableCreateCompanionBuilder,
      $$SourcesTableUpdateCompanionBuilder,
      (Source, $$SourcesTableReferences),
      Source,
      PrefetchHooks Function({bool audioFilesRefs, bool scanJobsRefs})
    >;
typedef $$ArtistsTableCreateCompanionBuilder = ArtistsCompanion Function({
  required String id,
  required String name,
  required String normalizedName,
  Value<String?> artworkRef,
  Value<int> rowid,
});
typedef $$ArtistsTableUpdateCompanionBuilder = ArtistsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> normalizedName,
  Value<String?> artworkRef,
  Value<int> rowid,
});

final class $$ArtistsTableReferences extends BaseReferences<_$AppDatabase, $ArtistsTable, Artist> {
  $$ArtistsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TracksTable, List<TrackRow>> _tracksRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.tracks, aliasName: 'artists__id__tracks__artist_id');

  $$TracksTableProcessedTableManager get tracksRefs {
    final manager = $$TracksTableTableManager(
      $_db,
      $_db.tracks,
    ).filter((f) => f.artistId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tracksRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$ArtistsTableFilterComposer extends Composer<_$AppDatabase, $ArtistsTable> {
  $$ArtistsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get normalizedName =>
      $composableBuilder(column: $table.normalizedName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get artworkRef =>
      $composableBuilder(column: $table.artworkRef, builder: (column) => ColumnFilters(column));

  Expression<bool> tracksRefs(Expression<bool> Function($$TracksTableFilterComposer f) f) {
    final $$TracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.artistId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableFilterComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ArtistsTableOrderingComposer extends Composer<_$AppDatabase, $ArtistsTable> {
  $$ArtistsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get normalizedName => $composableBuilder(
    column: $table.normalizedName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artworkRef =>
      $composableBuilder(column: $table.artworkRef, builder: (column) => ColumnOrderings(column));
}

class $$ArtistsTableAnnotationComposer extends Composer<_$AppDatabase, $ArtistsTable> {
  $$ArtistsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get normalizedName =>
      $composableBuilder(column: $table.normalizedName, builder: (column) => column);

  GeneratedColumn<String> get artworkRef =>
      $composableBuilder(column: $table.artworkRef, builder: (column) => column);

  Expression<T> tracksRefs<T extends Object>(
    Expression<T> Function($$TracksTableAnnotationComposer a) f,
  ) {
    final $$TracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.artistId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableAnnotationComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ArtistsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ArtistsTable,
          Artist,
          $$ArtistsTableFilterComposer,
          $$ArtistsTableOrderingComposer,
          $$ArtistsTableAnnotationComposer,
          $$ArtistsTableCreateCompanionBuilder,
          $$ArtistsTableUpdateCompanionBuilder,
          (Artist, $$ArtistsTableReferences),
          Artist,
          PrefetchHooks Function({bool tracksRefs})
        > {
  $$ArtistsTableTableManager(_$AppDatabase db, $ArtistsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ArtistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ArtistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ArtistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> normalizedName = const Value.absent(),
                Value<String?> artworkRef = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ArtistsCompanion(
                id: id,
                name: name,
                normalizedName: normalizedName,
                artworkRef: artworkRef,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String normalizedName,
                Value<String?> artworkRef = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ArtistsCompanion.insert(
                id: id,
                name: name,
                normalizedName: normalizedName,
                artworkRef: artworkRef,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ArtistsTable, Artist>(table),
                  $$ArtistsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({tracksRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (tracksRefs) db.tracks],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (tracksRefs)
                    await $_getPrefetchedDataByColumns<
                      Artist,
                      $ArtistsTable,
                      TrackRow,
                      $TracksTable
                    >(
                      currentTable: table,
                      referencedTable: $$ArtistsTableReferences._tracksRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ArtistsTableReferences(db, table, p0).tracksRefs,
                      currentColumn: 'id',
                      referencedColumn: 'artist_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ArtistsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ArtistsTable,
      Artist,
      $$ArtistsTableFilterComposer,
      $$ArtistsTableOrderingComposer,
      $$ArtistsTableAnnotationComposer,
      $$ArtistsTableCreateCompanionBuilder,
      $$ArtistsTableUpdateCompanionBuilder,
      (Artist, $$ArtistsTableReferences),
      Artist,
      PrefetchHooks Function({bool tracksRefs})
    >;
typedef $$TracksTableCreateCompanionBuilder = TracksCompanion Function({
  required String id,
  required String identityKey,
  required String primaryFileId,
  required String title,
  Value<String?> artistId,
  Value<String?> albumName,
  Value<int?> durationMs,
  Value<String?> mimeType,
  Value<String?> container,
  Value<String?> codec,
  Value<String> titleSource,
  Value<String> artistSource,
  Value<String?> artworkRef,
  Value<String> albumSource,
  Value<String?> lyricsText,
  Value<String?> lyricsSource,
  Value<String?> lyricsFileName,
  Value<String?> scannedTitle,
  Value<String?> scannedArtistName,
  Value<String?> scannedAlbumName,
  Value<int> rowid,
});
typedef $$TracksTableUpdateCompanionBuilder = TracksCompanion Function({
  Value<String> id,
  Value<String> identityKey,
  Value<String> primaryFileId,
  Value<String> title,
  Value<String?> artistId,
  Value<String?> albumName,
  Value<int?> durationMs,
  Value<String?> mimeType,
  Value<String?> container,
  Value<String?> codec,
  Value<String> titleSource,
  Value<String> artistSource,
  Value<String?> artworkRef,
  Value<String> albumSource,
  Value<String?> lyricsText,
  Value<String?> lyricsSource,
  Value<String?> lyricsFileName,
  Value<String?> scannedTitle,
  Value<String?> scannedArtistName,
  Value<String?> scannedAlbumName,
  Value<int> rowid,
});

final class $$TracksTableReferences extends BaseReferences<_$AppDatabase, $TracksTable, TrackRow> {
  $$TracksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AudioFilesTable _primaryFileIdTable(_$AppDatabase db) =>
      db.audioFiles.createAlias('tracks__primary_file_id__audio_files__id');

  $$AudioFilesTableProcessedTableManager get primaryFileId {
    final $_column = $_itemColumn<String>('primary_file_id')!;

    final manager = $$AudioFilesTableTableManager(
      $_db,
      $_db.audioFiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_primaryFileIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $ArtistsTable _artistIdTable(_$AppDatabase db) =>
      db.artists.createAlias('tracks__artist_id__artists__id');

  $$ArtistsTableProcessedTableManager? get artistId {
    final $_column = $_itemColumn<String>('artist_id');
    if ($_column == null) return null;
    final manager = $$ArtistsTableTableManager(
      $_db,
      $_db.artists,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_artistIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$AudioFilesTable, List<AudioFile>> _audioFilesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.audioFiles, aliasName: 'tracks__id__audio_files__track_id');

  $$AudioFilesTableProcessedTableManager get audioFilesRefs {
    final manager = $$AudioFilesTableTableManager(
      $_db,
      $_db.audioFiles,
    ).filter((f) => f.trackId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_audioFilesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$TrackGenresTable, List<TrackGenre>> _trackGenresRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.trackGenres,
    aliasName: 'tracks__id__track_genres__track_id',
  );

  $$TrackGenresTableProcessedTableManager get trackGenresRefs {
    final manager = $$TrackGenresTableTableManager(
      $_db,
      $_db.trackGenres,
    ).filter((f) => f.trackId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_trackGenresRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$TrackGenreTagsTable, List<TrackGenreTag>> _trackGenreTagsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.trackGenreTags,
    aliasName: 'tracks__id__track_genre_tags__track_id',
  );

  $$TrackGenreTagsTableProcessedTableManager get trackGenreTagsRefs {
    final manager = $$TrackGenreTagsTableTableManager(
      $_db,
      $_db.trackGenreTags,
    ).filter((f) => f.trackId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_trackGenreTagsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PlaybackSnapshotsTable, List<PlaybackSnapshotRow>>
  _playbackSnapshotsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.playbackSnapshots,
    aliasName: 'tracks__id__playback_snapshot__current_track_id',
  );

  $$PlaybackSnapshotsTableProcessedTableManager get playbackSnapshotsRefs {
    final manager = $$PlaybackSnapshotsTableTableManager(
      $_db,
      $_db.playbackSnapshots,
    ).filter((f) => f.currentTrackId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_playbackSnapshotsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$FavoritesTable, List<Favorite>> _favoritesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.favorites, aliasName: 'tracks__id__favorites__track_id');

  $$FavoritesTableProcessedTableManager get favoritesRefs {
    final manager = $$FavoritesTableTableManager(
      $_db,
      $_db.favorites,
    ).filter((f) => f.trackId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_favoritesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PlaylistItemsTable, List<PlaylistItem>> _playlistItemsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.playlistItems,
    aliasName: 'tracks__id__playlist_items__track_id',
  );

  $$PlaylistItemsTableProcessedTableManager get playlistItemsRefs {
    final manager = $$PlaylistItemsTableTableManager(
      $_db,
      $_db.playlistItems,
    ).filter((f) => f.trackId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_playlistItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PlayHistoryTable, List<PlayHistoryRow>> _playHistoryRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.playHistory,
    aliasName: 'tracks__id__play_history__track_id',
  );

  $$PlayHistoryTableProcessedTableManager get playHistoryRefs {
    final manager = $$PlayHistoryTableTableManager(
      $_db,
      $_db.playHistory,
    ).filter((f) => f.trackId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_playHistoryRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$GenreOverridesTable, List<GenreOverride>> _genreOverridesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.genreOverrides,
    aliasName: 'tracks__id__genre_overrides__track_id',
  );

  $$GenreOverridesTableProcessedTableManager get genreOverridesRefs {
    final manager = $$GenreOverridesTableTableManager(
      $_db,
      $_db.genreOverrides,
    ).filter((f) => f.trackId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_genreOverridesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$TracksTableFilterComposer extends Composer<_$AppDatabase, $TracksTable> {
  $$TracksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get identityKey =>
      $composableBuilder(column: $table.identityKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get albumName =>
      $composableBuilder(column: $table.albumName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationMs =>
      $composableBuilder(column: $table.durationMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get container =>
      $composableBuilder(column: $table.container, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get codec =>
      $composableBuilder(column: $table.codec, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get titleSource =>
      $composableBuilder(column: $table.titleSource, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get artistSource =>
      $composableBuilder(column: $table.artistSource, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get artworkRef =>
      $composableBuilder(column: $table.artworkRef, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get albumSource =>
      $composableBuilder(column: $table.albumSource, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lyricsText =>
      $composableBuilder(column: $table.lyricsText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lyricsSource =>
      $composableBuilder(column: $table.lyricsSource, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lyricsFileName =>
      $composableBuilder(column: $table.lyricsFileName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get scannedTitle =>
      $composableBuilder(column: $table.scannedTitle, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get scannedArtistName => $composableBuilder(
    column: $table.scannedArtistName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scannedAlbumName => $composableBuilder(
    column: $table.scannedAlbumName,
    builder: (column) => ColumnFilters(column),
  );

  $$AudioFilesTableFilterComposer get primaryFileId {
    final $$AudioFilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.primaryFileId,
      referencedTable: $db.audioFiles,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AudioFilesTableFilterComposer(
            $db: $db,
            $table: $db.audioFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ArtistsTableFilterComposer get artistId {
    final $$ArtistsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.artistId,
      referencedTable: $db.artists,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArtistsTableFilterComposer(
            $db: $db,
            $table: $db.artists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> audioFilesRefs(Expression<bool> Function($$AudioFilesTableFilterComposer f) f) {
    final $$AudioFilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.audioFiles,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AudioFilesTableFilterComposer(
            $db: $db,
            $table: $db.audioFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> trackGenresRefs(
    Expression<bool> Function($$TrackGenresTableFilterComposer f) f,
  ) {
    final $$TrackGenresTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.trackGenres,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TrackGenresTableFilterComposer(
            $db: $db,
            $table: $db.trackGenres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> trackGenreTagsRefs(
    Expression<bool> Function($$TrackGenreTagsTableFilterComposer f) f,
  ) {
    final $$TrackGenreTagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.trackGenreTags,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TrackGenreTagsTableFilterComposer(
            $db: $db,
            $table: $db.trackGenreTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> playbackSnapshotsRefs(
    Expression<bool> Function($$PlaybackSnapshotsTableFilterComposer f) f,
  ) {
    final $$PlaybackSnapshotsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playbackSnapshots,
      getReferencedColumn: (t) => t.currentTrackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaybackSnapshotsTableFilterComposer(
            $db: $db,
            $table: $db.playbackSnapshots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> favoritesRefs(Expression<bool> Function($$FavoritesTableFilterComposer f) f) {
    final $$FavoritesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.favorites,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FavoritesTableFilterComposer(
            $db: $db,
            $table: $db.favorites,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> playlistItemsRefs(
    Expression<bool> Function($$PlaylistItemsTableFilterComposer f) f,
  ) {
    final $$PlaylistItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playlistItems,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaylistItemsTableFilterComposer(
            $db: $db,
            $table: $db.playlistItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> playHistoryRefs(
    Expression<bool> Function($$PlayHistoryTableFilterComposer f) f,
  ) {
    final $$PlayHistoryTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playHistory,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlayHistoryTableFilterComposer(
            $db: $db,
            $table: $db.playHistory,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> genreOverridesRefs(
    Expression<bool> Function($$GenreOverridesTableFilterComposer f) f,
  ) {
    final $$GenreOverridesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.genreOverrides,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenreOverridesTableFilterComposer(
            $db: $db,
            $table: $db.genreOverrides,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TracksTableOrderingComposer extends Composer<_$AppDatabase, $TracksTable> {
  $$TracksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get identityKey =>
      $composableBuilder(column: $table.identityKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get albumName =>
      $composableBuilder(column: $table.albumName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationMs =>
      $composableBuilder(column: $table.durationMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get container =>
      $composableBuilder(column: $table.container, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get codec =>
      $composableBuilder(column: $table.codec, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get titleSource =>
      $composableBuilder(column: $table.titleSource, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get artistSource =>
      $composableBuilder(column: $table.artistSource, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get artworkRef =>
      $composableBuilder(column: $table.artworkRef, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get albumSource =>
      $composableBuilder(column: $table.albumSource, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lyricsText =>
      $composableBuilder(column: $table.lyricsText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lyricsSource =>
      $composableBuilder(column: $table.lyricsSource, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lyricsFileName => $composableBuilder(
    column: $table.lyricsFileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scannedTitle =>
      $composableBuilder(column: $table.scannedTitle, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get scannedArtistName => $composableBuilder(
    column: $table.scannedArtistName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scannedAlbumName => $composableBuilder(
    column: $table.scannedAlbumName,
    builder: (column) => ColumnOrderings(column),
  );

  $$AudioFilesTableOrderingComposer get primaryFileId {
    final $$AudioFilesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.primaryFileId,
      referencedTable: $db.audioFiles,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AudioFilesTableOrderingComposer(
            $db: $db,
            $table: $db.audioFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ArtistsTableOrderingComposer get artistId {
    final $$ArtistsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.artistId,
      referencedTable: $db.artists,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArtistsTableOrderingComposer(
            $db: $db,
            $table: $db.artists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TracksTableAnnotationComposer extends Composer<_$AppDatabase, $TracksTable> {
  $$TracksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get identityKey =>
      $composableBuilder(column: $table.identityKey, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get albumName =>
      $composableBuilder(column: $table.albumName, builder: (column) => column);

  GeneratedColumn<int> get durationMs =>
      $composableBuilder(column: $table.durationMs, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<String> get container =>
      $composableBuilder(column: $table.container, builder: (column) => column);

  GeneratedColumn<String> get codec =>
      $composableBuilder(column: $table.codec, builder: (column) => column);

  GeneratedColumn<String> get titleSource =>
      $composableBuilder(column: $table.titleSource, builder: (column) => column);

  GeneratedColumn<String> get artistSource =>
      $composableBuilder(column: $table.artistSource, builder: (column) => column);

  GeneratedColumn<String> get artworkRef =>
      $composableBuilder(column: $table.artworkRef, builder: (column) => column);

  GeneratedColumn<String> get albumSource =>
      $composableBuilder(column: $table.albumSource, builder: (column) => column);

  GeneratedColumn<String> get lyricsText =>
      $composableBuilder(column: $table.lyricsText, builder: (column) => column);

  GeneratedColumn<String> get lyricsSource =>
      $composableBuilder(column: $table.lyricsSource, builder: (column) => column);

  GeneratedColumn<String> get lyricsFileName =>
      $composableBuilder(column: $table.lyricsFileName, builder: (column) => column);

  GeneratedColumn<String> get scannedTitle =>
      $composableBuilder(column: $table.scannedTitle, builder: (column) => column);

  GeneratedColumn<String> get scannedArtistName =>
      $composableBuilder(column: $table.scannedArtistName, builder: (column) => column);

  GeneratedColumn<String> get scannedAlbumName =>
      $composableBuilder(column: $table.scannedAlbumName, builder: (column) => column);

  $$AudioFilesTableAnnotationComposer get primaryFileId {
    final $$AudioFilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.primaryFileId,
      referencedTable: $db.audioFiles,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AudioFilesTableAnnotationComposer(
            $db: $db,
            $table: $db.audioFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ArtistsTableAnnotationComposer get artistId {
    final $$ArtistsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.artistId,
      referencedTable: $db.artists,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArtistsTableAnnotationComposer(
            $db: $db,
            $table: $db.artists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> audioFilesRefs<T extends Object>(
    Expression<T> Function($$AudioFilesTableAnnotationComposer a) f,
  ) {
    final $$AudioFilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.audioFiles,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AudioFilesTableAnnotationComposer(
            $db: $db,
            $table: $db.audioFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> trackGenresRefs<T extends Object>(
    Expression<T> Function($$TrackGenresTableAnnotationComposer a) f,
  ) {
    final $$TrackGenresTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.trackGenres,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TrackGenresTableAnnotationComposer(
            $db: $db,
            $table: $db.trackGenres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> trackGenreTagsRefs<T extends Object>(
    Expression<T> Function($$TrackGenreTagsTableAnnotationComposer a) f,
  ) {
    final $$TrackGenreTagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.trackGenreTags,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TrackGenreTagsTableAnnotationComposer(
            $db: $db,
            $table: $db.trackGenreTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> playbackSnapshotsRefs<T extends Object>(
    Expression<T> Function($$PlaybackSnapshotsTableAnnotationComposer a) f,
  ) {
    final $$PlaybackSnapshotsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playbackSnapshots,
      getReferencedColumn: (t) => t.currentTrackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaybackSnapshotsTableAnnotationComposer(
            $db: $db,
            $table: $db.playbackSnapshots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> favoritesRefs<T extends Object>(
    Expression<T> Function($$FavoritesTableAnnotationComposer a) f,
  ) {
    final $$FavoritesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.favorites,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FavoritesTableAnnotationComposer(
            $db: $db,
            $table: $db.favorites,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> playlistItemsRefs<T extends Object>(
    Expression<T> Function($$PlaylistItemsTableAnnotationComposer a) f,
  ) {
    final $$PlaylistItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playlistItems,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaylistItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.playlistItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> playHistoryRefs<T extends Object>(
    Expression<T> Function($$PlayHistoryTableAnnotationComposer a) f,
  ) {
    final $$PlayHistoryTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playHistory,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlayHistoryTableAnnotationComposer(
            $db: $db,
            $table: $db.playHistory,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> genreOverridesRefs<T extends Object>(
    Expression<T> Function($$GenreOverridesTableAnnotationComposer a) f,
  ) {
    final $$GenreOverridesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.genreOverrides,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenreOverridesTableAnnotationComposer(
            $db: $db,
            $table: $db.genreOverrides,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TracksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TracksTable,
          TrackRow,
          $$TracksTableFilterComposer,
          $$TracksTableOrderingComposer,
          $$TracksTableAnnotationComposer,
          $$TracksTableCreateCompanionBuilder,
          $$TracksTableUpdateCompanionBuilder,
          (TrackRow, $$TracksTableReferences),
          TrackRow,
          PrefetchHooks Function({
            bool primaryFileId,
            bool artistId,
            bool audioFilesRefs,
            bool trackGenresRefs,
            bool trackGenreTagsRefs,
            bool playbackSnapshotsRefs,
            bool favoritesRefs,
            bool playlistItemsRefs,
            bool playHistoryRefs,
            bool genreOverridesRefs,
          })
        > {
  $$TracksTableTableManager(_$AppDatabase db, $TracksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TracksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TracksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TracksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> identityKey = const Value.absent(),
                Value<String> primaryFileId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> artistId = const Value.absent(),
                Value<String?> albumName = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<String?> container = const Value.absent(),
                Value<String?> codec = const Value.absent(),
                Value<String> titleSource = const Value.absent(),
                Value<String> artistSource = const Value.absent(),
                Value<String?> artworkRef = const Value.absent(),
                Value<String> albumSource = const Value.absent(),
                Value<String?> lyricsText = const Value.absent(),
                Value<String?> lyricsSource = const Value.absent(),
                Value<String?> lyricsFileName = const Value.absent(),
                Value<String?> scannedTitle = const Value.absent(),
                Value<String?> scannedArtistName = const Value.absent(),
                Value<String?> scannedAlbumName = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TracksCompanion(
                id: id,
                identityKey: identityKey,
                primaryFileId: primaryFileId,
                title: title,
                artistId: artistId,
                albumName: albumName,
                durationMs: durationMs,
                mimeType: mimeType,
                container: container,
                codec: codec,
                titleSource: titleSource,
                artistSource: artistSource,
                artworkRef: artworkRef,
                albumSource: albumSource,
                lyricsText: lyricsText,
                lyricsSource: lyricsSource,
                lyricsFileName: lyricsFileName,
                scannedTitle: scannedTitle,
                scannedArtistName: scannedArtistName,
                scannedAlbumName: scannedAlbumName,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String identityKey,
                required String primaryFileId,
                required String title,
                Value<String?> artistId = const Value.absent(),
                Value<String?> albumName = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<String?> container = const Value.absent(),
                Value<String?> codec = const Value.absent(),
                Value<String> titleSource = const Value.absent(),
                Value<String> artistSource = const Value.absent(),
                Value<String?> artworkRef = const Value.absent(),
                Value<String> albumSource = const Value.absent(),
                Value<String?> lyricsText = const Value.absent(),
                Value<String?> lyricsSource = const Value.absent(),
                Value<String?> lyricsFileName = const Value.absent(),
                Value<String?> scannedTitle = const Value.absent(),
                Value<String?> scannedArtistName = const Value.absent(),
                Value<String?> scannedAlbumName = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TracksCompanion.insert(
                id: id,
                identityKey: identityKey,
                primaryFileId: primaryFileId,
                title: title,
                artistId: artistId,
                albumName: albumName,
                durationMs: durationMs,
                mimeType: mimeType,
                container: container,
                codec: codec,
                titleSource: titleSource,
                artistSource: artistSource,
                artworkRef: artworkRef,
                albumSource: albumSource,
                lyricsText: lyricsText,
                lyricsSource: lyricsSource,
                lyricsFileName: lyricsFileName,
                scannedTitle: scannedTitle,
                scannedArtistName: scannedArtistName,
                scannedAlbumName: scannedAlbumName,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TracksTable, TrackRow>(table),
                  $$TracksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                primaryFileId = false,
                artistId = false,
                audioFilesRefs = false,
                trackGenresRefs = false,
                trackGenreTagsRefs = false,
                playbackSnapshotsRefs = false,
                favoritesRefs = false,
                playlistItemsRefs = false,
                playHistoryRefs = false,
                genreOverridesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (audioFilesRefs) db.audioFiles,
                    if (trackGenresRefs) db.trackGenres,
                    if (trackGenreTagsRefs) db.trackGenreTags,
                    if (playbackSnapshotsRefs) db.playbackSnapshots,
                    if (favoritesRefs) db.favorites,
                    if (playlistItemsRefs) db.playlistItems,
                    if (playHistoryRefs) db.playHistory,
                    if (genreOverridesRefs) db.genreOverrides,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (primaryFileId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.primaryFileId,
                            referencedTable: $$TracksTableReferences._primaryFileIdTable(db),
                            referencedColumn: $$TracksTableReferences._primaryFileIdTable(db).id,
                          ) as T;
                        }
                        if (artistId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.artistId,
                            referencedTable: $$TracksTableReferences._artistIdTable(db),
                            referencedColumn: $$TracksTableReferences._artistIdTable(db).id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (audioFilesRefs)
                        await $_getPrefetchedDataByColumns<
                          TrackRow,
                          $TracksTable,
                          AudioFile,
                          $AudioFilesTable
                        >(
                          currentTable: table,
                          referencedTable: $$TracksTableReferences._audioFilesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TracksTableReferences(db, table, p0).audioFilesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'track_id',
                          typedResults: items,
                        ),
                      if (trackGenresRefs)
                        await $_getPrefetchedDataByColumns<
                          TrackRow,
                          $TracksTable,
                          TrackGenre,
                          $TrackGenresTable
                        >(
                          currentTable: table,
                          referencedTable: $$TracksTableReferences._trackGenresRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TracksTableReferences(db, table, p0).trackGenresRefs,
                          currentColumn: 'id',
                          referencedColumn: 'track_id',
                          typedResults: items,
                        ),
                      if (trackGenreTagsRefs)
                        await $_getPrefetchedDataByColumns<
                          TrackRow,
                          $TracksTable,
                          TrackGenreTag,
                          $TrackGenreTagsTable
                        >(
                          currentTable: table,
                          referencedTable: $$TracksTableReferences._trackGenreTagsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TracksTableReferences(db, table, p0).trackGenreTagsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'track_id',
                          typedResults: items,
                        ),
                      if (playbackSnapshotsRefs)
                        await $_getPrefetchedDataByColumns<
                          TrackRow,
                          $TracksTable,
                          PlaybackSnapshotRow,
                          $PlaybackSnapshotsTable
                        >(
                          currentTable: table,
                          referencedTable: $$TracksTableReferences._playbackSnapshotsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TracksTableReferences(db, table, p0).playbackSnapshotsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'current_track_id',
                          typedResults: items,
                        ),
                      if (favoritesRefs)
                        await $_getPrefetchedDataByColumns<
                          TrackRow,
                          $TracksTable,
                          Favorite,
                          $FavoritesTable
                        >(
                          currentTable: table,
                          referencedTable: $$TracksTableReferences._favoritesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TracksTableReferences(db, table, p0).favoritesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'track_id',
                          typedResults: items,
                        ),
                      if (playlistItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          TrackRow,
                          $TracksTable,
                          PlaylistItem,
                          $PlaylistItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$TracksTableReferences._playlistItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TracksTableReferences(db, table, p0).playlistItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'track_id',
                          typedResults: items,
                        ),
                      if (playHistoryRefs)
                        await $_getPrefetchedDataByColumns<
                          TrackRow,
                          $TracksTable,
                          PlayHistoryRow,
                          $PlayHistoryTable
                        >(
                          currentTable: table,
                          referencedTable: $$TracksTableReferences._playHistoryRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TracksTableReferences(db, table, p0).playHistoryRefs,
                          currentColumn: 'id',
                          referencedColumn: 'track_id',
                          typedResults: items,
                        ),
                      if (genreOverridesRefs)
                        await $_getPrefetchedDataByColumns<
                          TrackRow,
                          $TracksTable,
                          GenreOverride,
                          $GenreOverridesTable
                        >(
                          currentTable: table,
                          referencedTable: $$TracksTableReferences._genreOverridesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TracksTableReferences(db, table, p0).genreOverridesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'track_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TracksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TracksTable,
      TrackRow,
      $$TracksTableFilterComposer,
      $$TracksTableOrderingComposer,
      $$TracksTableAnnotationComposer,
      $$TracksTableCreateCompanionBuilder,
      $$TracksTableUpdateCompanionBuilder,
      (TrackRow, $$TracksTableReferences),
      TrackRow,
      PrefetchHooks Function({
        bool primaryFileId,
        bool artistId,
        bool audioFilesRefs,
        bool trackGenresRefs,
        bool trackGenreTagsRefs,
        bool playbackSnapshotsRefs,
        bool favoritesRefs,
        bool playlistItemsRefs,
        bool playHistoryRefs,
        bool genreOverridesRefs,
      })
    >;
typedef $$AudioFilesTableCreateCompanionBuilder = AudioFilesCompanion Function({
  required String id,
  required String sourceId,
  required String externalId,
  required String uri,
  required String relativePath,
  Value<int?> sizeBytes,
  Value<int?> mtimeMs,
  Value<String?> contentHash,
  required String identityKey,
  Value<String> availability,
  Value<String?> trackId,
  Value<int> rowid,
});
typedef $$AudioFilesTableUpdateCompanionBuilder = AudioFilesCompanion Function({
  Value<String> id,
  Value<String> sourceId,
  Value<String> externalId,
  Value<String> uri,
  Value<String> relativePath,
  Value<int?> sizeBytes,
  Value<int?> mtimeMs,
  Value<String?> contentHash,
  Value<String> identityKey,
  Value<String> availability,
  Value<String?> trackId,
  Value<int> rowid,
});

final class $$AudioFilesTableReferences
    extends BaseReferences<_$AppDatabase, $AudioFilesTable, AudioFile> {
  $$AudioFilesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SourcesTable _sourceIdTable(_$AppDatabase db) =>
      db.sources.createAlias('audio_files__source_id__sources__id');

  $$SourcesTableProcessedTableManager get sourceId {
    final $_column = $_itemColumn<String>('source_id')!;

    final manager = $$SourcesTableTableManager(
      $_db,
      $_db.sources,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sourceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $TracksTable _trackIdTable(_$AppDatabase db) =>
      db.tracks.createAlias('audio_files__track_id__tracks__id');

  $$TracksTableProcessedTableManager? get trackId {
    final $_column = $_itemColumn<String>('track_id');
    if ($_column == null) return null;
    final manager = $$TracksTableTableManager(
      $_db,
      $_db.tracks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$TracksTable, List<TrackRow>> _tracksRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.tracks,
        aliasName: 'audio_files__id__tracks__primary_file_id',
      );

  $$TracksTableProcessedTableManager get tracksRefs {
    final manager = $$TracksTableTableManager(
      $_db,
      $_db.tracks,
    ).filter((f) => f.primaryFileId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tracksRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$AudioFilesTableFilterComposer extends Composer<_$AppDatabase, $AudioFilesTable> {
  $$AudioFilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get externalId =>
      $composableBuilder(column: $table.externalId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uri =>
      $composableBuilder(column: $table.uri, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get relativePath =>
      $composableBuilder(column: $table.relativePath, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get mtimeMs =>
      $composableBuilder(column: $table.mtimeMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get contentHash =>
      $composableBuilder(column: $table.contentHash, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get identityKey =>
      $composableBuilder(column: $table.identityKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get availability =>
      $composableBuilder(column: $table.availability, builder: (column) => ColumnFilters(column));

  $$SourcesTableFilterComposer get sourceId {
    final $$SourcesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceId,
      referencedTable: $db.sources,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SourcesTableFilterComposer(
            $db: $db,
            $table: $db.sources,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TracksTableFilterComposer get trackId {
    final $$TracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableFilterComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> tracksRefs(Expression<bool> Function($$TracksTableFilterComposer f) f) {
    final $$TracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.primaryFileId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableFilterComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AudioFilesTableOrderingComposer extends Composer<_$AppDatabase, $AudioFilesTable> {
  $$AudioFilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get externalId =>
      $composableBuilder(column: $table.externalId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uri =>
      $composableBuilder(column: $table.uri, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get relativePath =>
      $composableBuilder(column: $table.relativePath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get mtimeMs =>
      $composableBuilder(column: $table.mtimeMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get contentHash =>
      $composableBuilder(column: $table.contentHash, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get identityKey =>
      $composableBuilder(column: $table.identityKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get availability =>
      $composableBuilder(column: $table.availability, builder: (column) => ColumnOrderings(column));

  $$SourcesTableOrderingComposer get sourceId {
    final $$SourcesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceId,
      referencedTable: $db.sources,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SourcesTableOrderingComposer(
            $db: $db,
            $table: $db.sources,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TracksTableOrderingComposer get trackId {
    final $$TracksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableOrderingComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AudioFilesTableAnnotationComposer extends Composer<_$AppDatabase, $AudioFilesTable> {
  $$AudioFilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get externalId =>
      $composableBuilder(column: $table.externalId, builder: (column) => column);

  GeneratedColumn<String> get uri =>
      $composableBuilder(column: $table.uri, builder: (column) => column);

  GeneratedColumn<String> get relativePath =>
      $composableBuilder(column: $table.relativePath, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get mtimeMs =>
      $composableBuilder(column: $table.mtimeMs, builder: (column) => column);

  GeneratedColumn<String> get contentHash =>
      $composableBuilder(column: $table.contentHash, builder: (column) => column);

  GeneratedColumn<String> get identityKey =>
      $composableBuilder(column: $table.identityKey, builder: (column) => column);

  GeneratedColumn<String> get availability =>
      $composableBuilder(column: $table.availability, builder: (column) => column);

  $$SourcesTableAnnotationComposer get sourceId {
    final $$SourcesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceId,
      referencedTable: $db.sources,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SourcesTableAnnotationComposer(
            $db: $db,
            $table: $db.sources,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TracksTableAnnotationComposer get trackId {
    final $$TracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableAnnotationComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> tracksRefs<T extends Object>(
    Expression<T> Function($$TracksTableAnnotationComposer a) f,
  ) {
    final $$TracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.primaryFileId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableAnnotationComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AudioFilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AudioFilesTable,
          AudioFile,
          $$AudioFilesTableFilterComposer,
          $$AudioFilesTableOrderingComposer,
          $$AudioFilesTableAnnotationComposer,
          $$AudioFilesTableCreateCompanionBuilder,
          $$AudioFilesTableUpdateCompanionBuilder,
          (AudioFile, $$AudioFilesTableReferences),
          AudioFile,
          PrefetchHooks Function({bool sourceId, bool trackId, bool tracksRefs})
        > {
  $$AudioFilesTableTableManager(_$AppDatabase db, $AudioFilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AudioFilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AudioFilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AudioFilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sourceId = const Value.absent(),
                Value<String> externalId = const Value.absent(),
                Value<String> uri = const Value.absent(),
                Value<String> relativePath = const Value.absent(),
                Value<int?> sizeBytes = const Value.absent(),
                Value<int?> mtimeMs = const Value.absent(),
                Value<String?> contentHash = const Value.absent(),
                Value<String> identityKey = const Value.absent(),
                Value<String> availability = const Value.absent(),
                Value<String?> trackId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AudioFilesCompanion(
                id: id,
                sourceId: sourceId,
                externalId: externalId,
                uri: uri,
                relativePath: relativePath,
                sizeBytes: sizeBytes,
                mtimeMs: mtimeMs,
                contentHash: contentHash,
                identityKey: identityKey,
                availability: availability,
                trackId: trackId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sourceId,
                required String externalId,
                required String uri,
                required String relativePath,
                Value<int?> sizeBytes = const Value.absent(),
                Value<int?> mtimeMs = const Value.absent(),
                Value<String?> contentHash = const Value.absent(),
                required String identityKey,
                Value<String> availability = const Value.absent(),
                Value<String?> trackId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AudioFilesCompanion.insert(
                id: id,
                sourceId: sourceId,
                externalId: externalId,
                uri: uri,
                relativePath: relativePath,
                sizeBytes: sizeBytes,
                mtimeMs: mtimeMs,
                contentHash: contentHash,
                identityKey: identityKey,
                availability: availability,
                trackId: trackId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AudioFilesTable, AudioFile>(table),
                  $$AudioFilesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sourceId = false, trackId = false, tracksRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (tracksRefs) db.tracks],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sourceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sourceId,
                        referencedTable: $$AudioFilesTableReferences._sourceIdTable(db),
                        referencedColumn: $$AudioFilesTableReferences._sourceIdTable(db).id,
                      ) as T;
                    }
                    if (trackId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.trackId,
                        referencedTable: $$AudioFilesTableReferences._trackIdTable(db),
                        referencedColumn: $$AudioFilesTableReferences._trackIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (tracksRefs)
                    await $_getPrefetchedDataByColumns<
                      AudioFile,
                      $AudioFilesTable,
                      TrackRow,
                      $TracksTable
                    >(
                      currentTable: table,
                      referencedTable: $$AudioFilesTableReferences._tracksRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$AudioFilesTableReferences(db, table, p0).tracksRefs,
                      currentColumn: 'id',
                      referencedColumn: 'primary_file_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$AudioFilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AudioFilesTable,
      AudioFile,
      $$AudioFilesTableFilterComposer,
      $$AudioFilesTableOrderingComposer,
      $$AudioFilesTableAnnotationComposer,
      $$AudioFilesTableCreateCompanionBuilder,
      $$AudioFilesTableUpdateCompanionBuilder,
      (AudioFile, $$AudioFilesTableReferences),
      AudioFile,
      PrefetchHooks Function({bool sourceId, bool trackId, bool tracksRefs})
    >;
typedef $$GenresTableCreateCompanionBuilder = GenresCompanion Function({
  required String id,
  required String name,
  Value<bool> isPreset,
  Value<int> sortOrder,
  Value<int> rowid,
});
typedef $$GenresTableUpdateCompanionBuilder = GenresCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<bool> isPreset,
  Value<int> sortOrder,
  Value<int> rowid,
});

final class $$GenresTableReferences extends BaseReferences<_$AppDatabase, $GenresTable, Genre> {
  $$GenresTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TrackGenresTable, List<TrackGenre>> _trackGenresRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.trackGenres,
    aliasName: 'genres__id__track_genres__genre_id',
  );

  $$TrackGenresTableProcessedTableManager get trackGenresRefs {
    final manager = $$TrackGenresTableTableManager(
      $_db,
      $_db.trackGenres,
    ).filter((f) => f.genreId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_trackGenresRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$TrackGenreTagsTable, List<TrackGenreTag>> _trackGenreTagsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.trackGenreTags,
    aliasName: 'genres__id__track_genre_tags__genre_id',
  );

  $$TrackGenreTagsTableProcessedTableManager get trackGenreTagsRefs {
    final manager = $$TrackGenreTagsTableTableManager(
      $_db,
      $_db.trackGenreTags,
    ).filter((f) => f.genreId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_trackGenreTagsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$GenreOverridesTable, List<GenreOverride>> _genreOverridesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.genreOverrides,
    aliasName: 'genres__id__genre_overrides__genre_id',
  );

  $$GenreOverridesTableProcessedTableManager get genreOverridesRefs {
    final manager = $$GenreOverridesTableTableManager(
      $_db,
      $_db.genreOverrides,
    ).filter((f) => f.genreId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_genreOverridesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$GenreAliasesTable, List<GenreAliase>> _genreAliasesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.genreAliases,
    aliasName: 'genres__id__genre_aliases__genre_id',
  );

  $$GenreAliasesTableProcessedTableManager get genreAliasesRefs {
    final manager = $$GenreAliasesTableTableManager(
      $_db,
      $_db.genreAliases,
    ).filter((f) => f.genreId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_genreAliasesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$GenresTableFilterComposer extends Composer<_$AppDatabase, $GenresTable> {
  $$GenresTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isPreset =>
      $composableBuilder(column: $table.isPreset, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  Expression<bool> trackGenresRefs(
    Expression<bool> Function($$TrackGenresTableFilterComposer f) f,
  ) {
    final $$TrackGenresTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.trackGenres,
      getReferencedColumn: (t) => t.genreId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TrackGenresTableFilterComposer(
            $db: $db,
            $table: $db.trackGenres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> trackGenreTagsRefs(
    Expression<bool> Function($$TrackGenreTagsTableFilterComposer f) f,
  ) {
    final $$TrackGenreTagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.trackGenreTags,
      getReferencedColumn: (t) => t.genreId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TrackGenreTagsTableFilterComposer(
            $db: $db,
            $table: $db.trackGenreTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> genreOverridesRefs(
    Expression<bool> Function($$GenreOverridesTableFilterComposer f) f,
  ) {
    final $$GenreOverridesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.genreOverrides,
      getReferencedColumn: (t) => t.genreId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenreOverridesTableFilterComposer(
            $db: $db,
            $table: $db.genreOverrides,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> genreAliasesRefs(
    Expression<bool> Function($$GenreAliasesTableFilterComposer f) f,
  ) {
    final $$GenreAliasesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.genreAliases,
      getReferencedColumn: (t) => t.genreId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenreAliasesTableFilterComposer(
            $db: $db,
            $table: $db.genreAliases,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GenresTableOrderingComposer extends Composer<_$AppDatabase, $GenresTable> {
  $$GenresTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isPreset =>
      $composableBuilder(column: $table.isPreset, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => ColumnOrderings(column));
}

class $$GenresTableAnnotationComposer extends Composer<_$AppDatabase, $GenresTable> {
  $$GenresTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get isPreset =>
      $composableBuilder(column: $table.isPreset, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  Expression<T> trackGenresRefs<T extends Object>(
    Expression<T> Function($$TrackGenresTableAnnotationComposer a) f,
  ) {
    final $$TrackGenresTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.trackGenres,
      getReferencedColumn: (t) => t.genreId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TrackGenresTableAnnotationComposer(
            $db: $db,
            $table: $db.trackGenres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> trackGenreTagsRefs<T extends Object>(
    Expression<T> Function($$TrackGenreTagsTableAnnotationComposer a) f,
  ) {
    final $$TrackGenreTagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.trackGenreTags,
      getReferencedColumn: (t) => t.genreId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TrackGenreTagsTableAnnotationComposer(
            $db: $db,
            $table: $db.trackGenreTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> genreOverridesRefs<T extends Object>(
    Expression<T> Function($$GenreOverridesTableAnnotationComposer a) f,
  ) {
    final $$GenreOverridesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.genreOverrides,
      getReferencedColumn: (t) => t.genreId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenreOverridesTableAnnotationComposer(
            $db: $db,
            $table: $db.genreOverrides,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> genreAliasesRefs<T extends Object>(
    Expression<T> Function($$GenreAliasesTableAnnotationComposer a) f,
  ) {
    final $$GenreAliasesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.genreAliases,
      getReferencedColumn: (t) => t.genreId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenreAliasesTableAnnotationComposer(
            $db: $db,
            $table: $db.genreAliases,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GenresTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GenresTable,
          Genre,
          $$GenresTableFilterComposer,
          $$GenresTableOrderingComposer,
          $$GenresTableAnnotationComposer,
          $$GenresTableCreateCompanionBuilder,
          $$GenresTableUpdateCompanionBuilder,
          (Genre, $$GenresTableReferences),
          Genre,
          PrefetchHooks Function({
            bool trackGenresRefs,
            bool trackGenreTagsRefs,
            bool genreOverridesRefs,
            bool genreAliasesRefs,
          })
        > {
  $$GenresTableTableManager(_$AppDatabase db, $GenresTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$GenresTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$GenresTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GenresTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> isPreset = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GenresCompanion(
                id: id,
                name: name,
                isPreset: isPreset,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<bool> isPreset = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GenresCompanion.insert(
                id: id,
                name: name,
                isPreset: isPreset,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GenresTable, Genre>(table),
                  $$GenresTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                trackGenresRefs = false,
                trackGenreTagsRefs = false,
                genreOverridesRefs = false,
                genreAliasesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (trackGenresRefs) db.trackGenres,
                    if (trackGenreTagsRefs) db.trackGenreTags,
                    if (genreOverridesRefs) db.genreOverrides,
                    if (genreAliasesRefs) db.genreAliases,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (trackGenresRefs)
                        await $_getPrefetchedDataByColumns<
                          Genre,
                          $GenresTable,
                          TrackGenre,
                          $TrackGenresTable
                        >(
                          currentTable: table,
                          referencedTable: $$GenresTableReferences._trackGenresRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GenresTableReferences(db, table, p0).trackGenresRefs,
                          currentColumn: 'id',
                          referencedColumn: 'genre_id',
                          typedResults: items,
                        ),
                      if (trackGenreTagsRefs)
                        await $_getPrefetchedDataByColumns<
                          Genre,
                          $GenresTable,
                          TrackGenreTag,
                          $TrackGenreTagsTable
                        >(
                          currentTable: table,
                          referencedTable: $$GenresTableReferences._trackGenreTagsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GenresTableReferences(db, table, p0).trackGenreTagsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'genre_id',
                          typedResults: items,
                        ),
                      if (genreOverridesRefs)
                        await $_getPrefetchedDataByColumns<
                          Genre,
                          $GenresTable,
                          GenreOverride,
                          $GenreOverridesTable
                        >(
                          currentTable: table,
                          referencedTable: $$GenresTableReferences._genreOverridesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GenresTableReferences(db, table, p0).genreOverridesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'genre_id',
                          typedResults: items,
                        ),
                      if (genreAliasesRefs)
                        await $_getPrefetchedDataByColumns<
                          Genre,
                          $GenresTable,
                          GenreAliase,
                          $GenreAliasesTable
                        >(
                          currentTable: table,
                          referencedTable: $$GenresTableReferences._genreAliasesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GenresTableReferences(db, table, p0).genreAliasesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'genre_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$GenresTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GenresTable,
      Genre,
      $$GenresTableFilterComposer,
      $$GenresTableOrderingComposer,
      $$GenresTableAnnotationComposer,
      $$GenresTableCreateCompanionBuilder,
      $$GenresTableUpdateCompanionBuilder,
      (Genre, $$GenresTableReferences),
      Genre,
      PrefetchHooks Function({
        bool trackGenresRefs,
        bool trackGenreTagsRefs,
        bool genreOverridesRefs,
        bool genreAliasesRefs,
      })
    >;
typedef $$TrackGenresTableCreateCompanionBuilder = TrackGenresCompanion Function({
  required String trackId,
  required String genreId,
  required String origin,
  required String rawTagValue,
  Value<int> rowid,
});
typedef $$TrackGenresTableUpdateCompanionBuilder = TrackGenresCompanion Function({
  Value<String> trackId,
  Value<String> genreId,
  Value<String> origin,
  Value<String> rawTagValue,
  Value<int> rowid,
});

final class $$TrackGenresTableReferences
    extends BaseReferences<_$AppDatabase, $TrackGenresTable, TrackGenre> {
  $$TrackGenresTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TracksTable _trackIdTable(_$AppDatabase db) =>
      db.tracks.createAlias('track_genres__track_id__tracks__id');

  $$TracksTableProcessedTableManager get trackId {
    final $_column = $_itemColumn<String>('track_id')!;

    final manager = $$TracksTableTableManager(
      $_db,
      $_db.tracks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $GenresTable _genreIdTable(_$AppDatabase db) =>
      db.genres.createAlias('track_genres__genre_id__genres__id');

  $$GenresTableProcessedTableManager get genreId {
    final $_column = $_itemColumn<String>('genre_id')!;

    final manager = $$GenresTableTableManager(
      $_db,
      $_db.genres,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_genreIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$TrackGenresTableFilterComposer extends Composer<_$AppDatabase, $TrackGenresTable> {
  $$TrackGenresTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rawTagValue =>
      $composableBuilder(column: $table.rawTagValue, builder: (column) => ColumnFilters(column));

  $$TracksTableFilterComposer get trackId {
    final $$TracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableFilterComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableFilterComposer get genreId {
    final $$GenresTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableFilterComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TrackGenresTableOrderingComposer extends Composer<_$AppDatabase, $TrackGenresTable> {
  $$TrackGenresTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rawTagValue =>
      $composableBuilder(column: $table.rawTagValue, builder: (column) => ColumnOrderings(column));

  $$TracksTableOrderingComposer get trackId {
    final $$TracksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableOrderingComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableOrderingComposer get genreId {
    final $$GenresTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableOrderingComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TrackGenresTableAnnotationComposer extends Composer<_$AppDatabase, $TrackGenresTable> {
  $$TrackGenresTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<String> get rawTagValue =>
      $composableBuilder(column: $table.rawTagValue, builder: (column) => column);

  $$TracksTableAnnotationComposer get trackId {
    final $$TracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableAnnotationComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableAnnotationComposer get genreId {
    final $$GenresTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableAnnotationComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TrackGenresTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TrackGenresTable,
          TrackGenre,
          $$TrackGenresTableFilterComposer,
          $$TrackGenresTableOrderingComposer,
          $$TrackGenresTableAnnotationComposer,
          $$TrackGenresTableCreateCompanionBuilder,
          $$TrackGenresTableUpdateCompanionBuilder,
          (TrackGenre, $$TrackGenresTableReferences),
          TrackGenre,
          PrefetchHooks Function({bool trackId, bool genreId})
        > {
  $$TrackGenresTableTableManager(_$AppDatabase db, $TrackGenresTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TrackGenresTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TrackGenresTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrackGenresTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> trackId = const Value.absent(),
                Value<String> genreId = const Value.absent(),
                Value<String> origin = const Value.absent(),
                Value<String> rawTagValue = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrackGenresCompanion(
                trackId: trackId,
                genreId: genreId,
                origin: origin,
                rawTagValue: rawTagValue,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String trackId,
                required String genreId,
                required String origin,
                required String rawTagValue,
                Value<int> rowid = const Value.absent(),
              }) => TrackGenresCompanion.insert(
                trackId: trackId,
                genreId: genreId,
                origin: origin,
                rawTagValue: rawTagValue,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TrackGenresTable, TrackGenre>(table),
                  $$TrackGenresTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trackId = false, genreId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (trackId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.trackId,
                        referencedTable: $$TrackGenresTableReferences._trackIdTable(db),
                        referencedColumn: $$TrackGenresTableReferences._trackIdTable(db).id,
                      ) as T;
                    }
                    if (genreId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.genreId,
                        referencedTable: $$TrackGenresTableReferences._genreIdTable(db),
                        referencedColumn: $$TrackGenresTableReferences._genreIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TrackGenresTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TrackGenresTable,
      TrackGenre,
      $$TrackGenresTableFilterComposer,
      $$TrackGenresTableOrderingComposer,
      $$TrackGenresTableAnnotationComposer,
      $$TrackGenresTableCreateCompanionBuilder,
      $$TrackGenresTableUpdateCompanionBuilder,
      (TrackGenre, $$TrackGenresTableReferences),
      TrackGenre,
      PrefetchHooks Function({bool trackId, bool genreId})
    >;
typedef $$TrackGenreTagsTableCreateCompanionBuilder = TrackGenreTagsCompanion Function({
  Value<int> id,
  required String trackId,
  required String genreId,
  required String rawTagValue,
  required int position,
});
typedef $$TrackGenreTagsTableUpdateCompanionBuilder = TrackGenreTagsCompanion Function({
  Value<int> id,
  Value<String> trackId,
  Value<String> genreId,
  Value<String> rawTagValue,
  Value<int> position,
});

final class $$TrackGenreTagsTableReferences
    extends BaseReferences<_$AppDatabase, $TrackGenreTagsTable, TrackGenreTag> {
  $$TrackGenreTagsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TracksTable _trackIdTable(_$AppDatabase db) =>
      db.tracks.createAlias('track_genre_tags__track_id__tracks__id');

  $$TracksTableProcessedTableManager get trackId {
    final $_column = $_itemColumn<String>('track_id')!;

    final manager = $$TracksTableTableManager(
      $_db,
      $_db.tracks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $GenresTable _genreIdTable(_$AppDatabase db) =>
      db.genres.createAlias('track_genre_tags__genre_id__genres__id');

  $$GenresTableProcessedTableManager get genreId {
    final $_column = $_itemColumn<String>('genre_id')!;

    final manager = $$GenresTableTableManager(
      $_db,
      $_db.genres,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_genreIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$TrackGenreTagsTableFilterComposer extends Composer<_$AppDatabase, $TrackGenreTagsTable> {
  $$TrackGenreTagsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rawTagValue =>
      $composableBuilder(column: $table.rawTagValue, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnFilters(column));

  $$TracksTableFilterComposer get trackId {
    final $$TracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableFilterComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableFilterComposer get genreId {
    final $$GenresTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableFilterComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TrackGenreTagsTableOrderingComposer extends Composer<_$AppDatabase, $TrackGenreTagsTable> {
  $$TrackGenreTagsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rawTagValue =>
      $composableBuilder(column: $table.rawTagValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnOrderings(column));

  $$TracksTableOrderingComposer get trackId {
    final $$TracksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableOrderingComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableOrderingComposer get genreId {
    final $$GenresTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableOrderingComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TrackGenreTagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TrackGenreTagsTable> {
  $$TrackGenreTagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get rawTagValue =>
      $composableBuilder(column: $table.rawTagValue, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  $$TracksTableAnnotationComposer get trackId {
    final $$TracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableAnnotationComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableAnnotationComposer get genreId {
    final $$GenresTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableAnnotationComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TrackGenreTagsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TrackGenreTagsTable,
          TrackGenreTag,
          $$TrackGenreTagsTableFilterComposer,
          $$TrackGenreTagsTableOrderingComposer,
          $$TrackGenreTagsTableAnnotationComposer,
          $$TrackGenreTagsTableCreateCompanionBuilder,
          $$TrackGenreTagsTableUpdateCompanionBuilder,
          (TrackGenreTag, $$TrackGenreTagsTableReferences),
          TrackGenreTag,
          PrefetchHooks Function({bool trackId, bool genreId})
        > {
  $$TrackGenreTagsTableTableManager(_$AppDatabase db, $TrackGenreTagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrackGenreTagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrackGenreTagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrackGenreTagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> trackId = const Value.absent(),
                Value<String> genreId = const Value.absent(),
                Value<String> rawTagValue = const Value.absent(),
                Value<int> position = const Value.absent(),
              }) => TrackGenreTagsCompanion(
                id: id,
                trackId: trackId,
                genreId: genreId,
                rawTagValue: rawTagValue,
                position: position,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String trackId,
                required String genreId,
                required String rawTagValue,
                required int position,
              }) => TrackGenreTagsCompanion.insert(
                id: id,
                trackId: trackId,
                genreId: genreId,
                rawTagValue: rawTagValue,
                position: position,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TrackGenreTagsTable, TrackGenreTag>(table),
                  $$TrackGenreTagsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trackId = false, genreId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (trackId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.trackId,
                        referencedTable: $$TrackGenreTagsTableReferences._trackIdTable(db),
                        referencedColumn: $$TrackGenreTagsTableReferences._trackIdTable(db).id,
                      ) as T;
                    }
                    if (genreId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.genreId,
                        referencedTable: $$TrackGenreTagsTableReferences._genreIdTable(db),
                        referencedColumn: $$TrackGenreTagsTableReferences._genreIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TrackGenreTagsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TrackGenreTagsTable,
      TrackGenreTag,
      $$TrackGenreTagsTableFilterComposer,
      $$TrackGenreTagsTableOrderingComposer,
      $$TrackGenreTagsTableAnnotationComposer,
      $$TrackGenreTagsTableCreateCompanionBuilder,
      $$TrackGenreTagsTableUpdateCompanionBuilder,
      (TrackGenreTag, $$TrackGenreTagsTableReferences),
      TrackGenreTag,
      PrefetchHooks Function({bool trackId, bool genreId})
    >;
typedef $$ScanJobsTableCreateCompanionBuilder = ScanJobsCompanion Function({
  required String id,
  Value<String?> sourceId,
  required String status,
  Value<int> processedCount,
  Value<int?> totalCount,
  Value<String?> errorSummary,
  required int startedAt,
  Value<int?> finishedAt,
  Value<int> rowid,
});
typedef $$ScanJobsTableUpdateCompanionBuilder = ScanJobsCompanion Function({
  Value<String> id,
  Value<String?> sourceId,
  Value<String> status,
  Value<int> processedCount,
  Value<int?> totalCount,
  Value<String?> errorSummary,
  Value<int> startedAt,
  Value<int?> finishedAt,
  Value<int> rowid,
});

final class $$ScanJobsTableReferences
    extends BaseReferences<_$AppDatabase, $ScanJobsTable, ScanJob> {
  $$ScanJobsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SourcesTable _sourceIdTable(_$AppDatabase db) =>
      db.sources.createAlias('scan_jobs__source_id__sources__id');

  $$SourcesTableProcessedTableManager? get sourceId {
    final $_column = $_itemColumn<String>('source_id');
    if ($_column == null) return null;
    final manager = $$SourcesTableTableManager(
      $_db,
      $_db.sources,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sourceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ScanJobsTableFilterComposer extends Composer<_$AppDatabase, $ScanJobsTable> {
  $$ScanJobsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get processedCount =>
      $composableBuilder(column: $table.processedCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalCount =>
      $composableBuilder(column: $table.totalCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get errorSummary =>
      $composableBuilder(column: $table.errorSummary, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get finishedAt =>
      $composableBuilder(column: $table.finishedAt, builder: (column) => ColumnFilters(column));

  $$SourcesTableFilterComposer get sourceId {
    final $$SourcesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceId,
      referencedTable: $db.sources,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SourcesTableFilterComposer(
            $db: $db,
            $table: $db.sources,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScanJobsTableOrderingComposer extends Composer<_$AppDatabase, $ScanJobsTable> {
  $$ScanJobsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get processedCount => $composableBuilder(
    column: $table.processedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalCount =>
      $composableBuilder(column: $table.totalCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get errorSummary =>
      $composableBuilder(column: $table.errorSummary, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get finishedAt =>
      $composableBuilder(column: $table.finishedAt, builder: (column) => ColumnOrderings(column));

  $$SourcesTableOrderingComposer get sourceId {
    final $$SourcesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceId,
      referencedTable: $db.sources,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SourcesTableOrderingComposer(
            $db: $db,
            $table: $db.sources,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScanJobsTableAnnotationComposer extends Composer<_$AppDatabase, $ScanJobsTable> {
  $$ScanJobsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get processedCount =>
      $composableBuilder(column: $table.processedCount, builder: (column) => column);

  GeneratedColumn<int> get totalCount =>
      $composableBuilder(column: $table.totalCount, builder: (column) => column);

  GeneratedColumn<String> get errorSummary =>
      $composableBuilder(column: $table.errorSummary, builder: (column) => column);

  GeneratedColumn<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<int> get finishedAt =>
      $composableBuilder(column: $table.finishedAt, builder: (column) => column);

  $$SourcesTableAnnotationComposer get sourceId {
    final $$SourcesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceId,
      referencedTable: $db.sources,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SourcesTableAnnotationComposer(
            $db: $db,
            $table: $db.sources,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScanJobsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScanJobsTable,
          ScanJob,
          $$ScanJobsTableFilterComposer,
          $$ScanJobsTableOrderingComposer,
          $$ScanJobsTableAnnotationComposer,
          $$ScanJobsTableCreateCompanionBuilder,
          $$ScanJobsTableUpdateCompanionBuilder,
          (ScanJob, $$ScanJobsTableReferences),
          ScanJob,
          PrefetchHooks Function({bool sourceId})
        > {
  $$ScanJobsTableTableManager(_$AppDatabase db, $ScanJobsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ScanJobsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ScanJobsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScanJobsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> sourceId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> processedCount = const Value.absent(),
                Value<int?> totalCount = const Value.absent(),
                Value<String?> errorSummary = const Value.absent(),
                Value<int> startedAt = const Value.absent(),
                Value<int?> finishedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScanJobsCompanion(
                id: id,
                sourceId: sourceId,
                status: status,
                processedCount: processedCount,
                totalCount: totalCount,
                errorSummary: errorSummary,
                startedAt: startedAt,
                finishedAt: finishedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> sourceId = const Value.absent(),
                required String status,
                Value<int> processedCount = const Value.absent(),
                Value<int?> totalCount = const Value.absent(),
                Value<String?> errorSummary = const Value.absent(),
                required int startedAt,
                Value<int?> finishedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScanJobsCompanion.insert(
                id: id,
                sourceId: sourceId,
                status: status,
                processedCount: processedCount,
                totalCount: totalCount,
                errorSummary: errorSummary,
                startedAt: startedAt,
                finishedAt: finishedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScanJobsTable, ScanJob>(table),
                  $$ScanJobsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sourceId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sourceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sourceId,
                        referencedTable: $$ScanJobsTableReferences._sourceIdTable(db),
                        referencedColumn: $$ScanJobsTableReferences._sourceIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ScanJobsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScanJobsTable,
      ScanJob,
      $$ScanJobsTableFilterComposer,
      $$ScanJobsTableOrderingComposer,
      $$ScanJobsTableAnnotationComposer,
      $$ScanJobsTableCreateCompanionBuilder,
      $$ScanJobsTableUpdateCompanionBuilder,
      (ScanJob, $$ScanJobsTableReferences),
      ScanJob,
      PrefetchHooks Function({bool sourceId})
    >;
typedef $$PlaybackSnapshotsTableCreateCompanionBuilder = PlaybackSnapshotsCompanion Function({
  Value<int> id,
  Value<String?> currentTrackId,
  Value<int> positionMs,
  required String queueJson,
  Value<String> mode,
  Value<int> queueVersion,
  required int updatedAt,
});
typedef $$PlaybackSnapshotsTableUpdateCompanionBuilder = PlaybackSnapshotsCompanion Function({
  Value<int> id,
  Value<String?> currentTrackId,
  Value<int> positionMs,
  Value<String> queueJson,
  Value<String> mode,
  Value<int> queueVersion,
  Value<int> updatedAt,
});

final class $$PlaybackSnapshotsTableReferences
    extends BaseReferences<_$AppDatabase, $PlaybackSnapshotsTable, PlaybackSnapshotRow> {
  $$PlaybackSnapshotsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TracksTable _currentTrackIdTable(_$AppDatabase db) =>
      db.tracks.createAlias('playback_snapshot__current_track_id__tracks__id');

  $$TracksTableProcessedTableManager? get currentTrackId {
    final $_column = $_itemColumn<String>('current_track_id');
    if ($_column == null) return null;
    final manager = $$TracksTableTableManager(
      $_db,
      $_db.tracks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_currentTrackIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PlaybackSnapshotsTableFilterComposer
    extends Composer<_$AppDatabase, $PlaybackSnapshotsTable> {
  $$PlaybackSnapshotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get positionMs =>
      $composableBuilder(column: $table.positionMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get queueJson =>
      $composableBuilder(column: $table.queueJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get queueVersion =>
      $composableBuilder(column: $table.queueVersion, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  $$TracksTableFilterComposer get currentTrackId {
    final $$TracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currentTrackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableFilterComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaybackSnapshotsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaybackSnapshotsTable> {
  $$PlaybackSnapshotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get positionMs =>
      $composableBuilder(column: $table.positionMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get queueJson =>
      $composableBuilder(column: $table.queueJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get queueVersion =>
      $composableBuilder(column: $table.queueVersion, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$TracksTableOrderingComposer get currentTrackId {
    final $$TracksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currentTrackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableOrderingComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaybackSnapshotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaybackSnapshotsTable> {
  $$PlaybackSnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get positionMs =>
      $composableBuilder(column: $table.positionMs, builder: (column) => column);

  GeneratedColumn<String> get queueJson =>
      $composableBuilder(column: $table.queueJson, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<int> get queueVersion =>
      $composableBuilder(column: $table.queueVersion, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$TracksTableAnnotationComposer get currentTrackId {
    final $$TracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currentTrackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableAnnotationComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaybackSnapshotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlaybackSnapshotsTable,
          PlaybackSnapshotRow,
          $$PlaybackSnapshotsTableFilterComposer,
          $$PlaybackSnapshotsTableOrderingComposer,
          $$PlaybackSnapshotsTableAnnotationComposer,
          $$PlaybackSnapshotsTableCreateCompanionBuilder,
          $$PlaybackSnapshotsTableUpdateCompanionBuilder,
          (PlaybackSnapshotRow, $$PlaybackSnapshotsTableReferences),
          PlaybackSnapshotRow,
          PrefetchHooks Function({bool currentTrackId})
        > {
  $$PlaybackSnapshotsTableTableManager(_$AppDatabase db, $PlaybackSnapshotsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaybackSnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaybackSnapshotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaybackSnapshotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> currentTrackId = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                Value<String> queueJson = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<int> queueVersion = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
              }) => PlaybackSnapshotsCompanion(
                id: id,
                currentTrackId: currentTrackId,
                positionMs: positionMs,
                queueJson: queueJson,
                mode: mode,
                queueVersion: queueVersion,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> currentTrackId = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                required String queueJson,
                Value<String> mode = const Value.absent(),
                Value<int> queueVersion = const Value.absent(),
                required int updatedAt,
              }) => PlaybackSnapshotsCompanion.insert(
                id: id,
                currentTrackId: currentTrackId,
                positionMs: positionMs,
                queueJson: queueJson,
                mode: mode,
                queueVersion: queueVersion,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlaybackSnapshotsTable, PlaybackSnapshotRow>(table),
                  $$PlaybackSnapshotsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({currentTrackId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (currentTrackId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.currentTrackId,
                        referencedTable: $$PlaybackSnapshotsTableReferences._currentTrackIdTable(
                          db,
                        ),
                        referencedColumn: $$PlaybackSnapshotsTableReferences
                            ._currentTrackIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PlaybackSnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlaybackSnapshotsTable,
      PlaybackSnapshotRow,
      $$PlaybackSnapshotsTableFilterComposer,
      $$PlaybackSnapshotsTableOrderingComposer,
      $$PlaybackSnapshotsTableAnnotationComposer,
      $$PlaybackSnapshotsTableCreateCompanionBuilder,
      $$PlaybackSnapshotsTableUpdateCompanionBuilder,
      (PlaybackSnapshotRow, $$PlaybackSnapshotsTableReferences),
      PlaybackSnapshotRow,
      PrefetchHooks Function({bool currentTrackId})
    >;
typedef $$FavoritesTableCreateCompanionBuilder = FavoritesCompanion Function({
  required String trackId,
  required int addedAt,
  Value<int> rowid,
});
typedef $$FavoritesTableUpdateCompanionBuilder = FavoritesCompanion Function({
  Value<String> trackId,
  Value<int> addedAt,
  Value<int> rowid,
});

final class $$FavoritesTableReferences
    extends BaseReferences<_$AppDatabase, $FavoritesTable, Favorite> {
  $$FavoritesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TracksTable _trackIdTable(_$AppDatabase db) =>
      db.tracks.createAlias('favorites__track_id__tracks__id');

  $$TracksTableProcessedTableManager get trackId {
    final $_column = $_itemColumn<String>('track_id')!;

    final manager = $$TracksTableTableManager(
      $_db,
      $_db.tracks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$FavoritesTableFilterComposer extends Composer<_$AppDatabase, $FavoritesTable> {
  $$FavoritesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnFilters(column));

  $$TracksTableFilterComposer get trackId {
    final $$TracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableFilterComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FavoritesTableOrderingComposer extends Composer<_$AppDatabase, $FavoritesTable> {
  $$FavoritesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnOrderings(column));

  $$TracksTableOrderingComposer get trackId {
    final $$TracksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableOrderingComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FavoritesTableAnnotationComposer extends Composer<_$AppDatabase, $FavoritesTable> {
  $$FavoritesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  $$TracksTableAnnotationComposer get trackId {
    final $$TracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableAnnotationComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FavoritesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FavoritesTable,
          Favorite,
          $$FavoritesTableFilterComposer,
          $$FavoritesTableOrderingComposer,
          $$FavoritesTableAnnotationComposer,
          $$FavoritesTableCreateCompanionBuilder,
          $$FavoritesTableUpdateCompanionBuilder,
          (Favorite, $$FavoritesTableReferences),
          Favorite,
          PrefetchHooks Function({bool trackId})
        > {
  $$FavoritesTableTableManager(_$AppDatabase db, $FavoritesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$FavoritesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$FavoritesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FavoritesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> trackId = const Value.absent(),
            Value<int> addedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => FavoritesCompanion(trackId: trackId, addedAt: addedAt, rowid: rowid),
          createCompanionCallback: ({
            required String trackId,
            required int addedAt,
            Value<int> rowid = const Value.absent(),
          }) => FavoritesCompanion.insert(trackId: trackId, addedAt: addedAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FavoritesTable, Favorite>(table),
                  $$FavoritesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trackId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (trackId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.trackId,
                        referencedTable: $$FavoritesTableReferences._trackIdTable(db),
                        referencedColumn: $$FavoritesTableReferences._trackIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$FavoritesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FavoritesTable,
      Favorite,
      $$FavoritesTableFilterComposer,
      $$FavoritesTableOrderingComposer,
      $$FavoritesTableAnnotationComposer,
      $$FavoritesTableCreateCompanionBuilder,
      $$FavoritesTableUpdateCompanionBuilder,
      (Favorite, $$FavoritesTableReferences),
      Favorite,
      PrefetchHooks Function({bool trackId})
    >;
typedef $$PlaylistsTableCreateCompanionBuilder = PlaylistsCompanion Function({
  required String id,
  required String name,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$PlaylistsTableUpdateCompanionBuilder = PlaylistsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

final class $$PlaylistsTableReferences
    extends BaseReferences<_$AppDatabase, $PlaylistsTable, Playlist> {
  $$PlaylistsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PlaylistItemsTable, List<PlaylistItem>> _playlistItemsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.playlistItems,
    aliasName: 'playlists__id__playlist_items__playlist_id',
  );

  $$PlaylistItemsTableProcessedTableManager get playlistItemsRefs {
    final manager = $$PlaylistItemsTableTableManager(
      $_db,
      $_db.playlistItems,
    ).filter((f) => f.playlistId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_playlistItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$PlaylistsTableFilterComposer extends Composer<_$AppDatabase, $PlaylistsTable> {
  $$PlaylistsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> playlistItemsRefs(
    Expression<bool> Function($$PlaylistItemsTableFilterComposer f) f,
  ) {
    final $$PlaylistItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playlistItems,
      getReferencedColumn: (t) => t.playlistId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaylistItemsTableFilterComposer(
            $db: $db,
            $table: $db.playlistItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlaylistsTableOrderingComposer extends Composer<_$AppDatabase, $PlaylistsTable> {
  $$PlaylistsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$PlaylistsTableAnnotationComposer extends Composer<_$AppDatabase, $PlaylistsTable> {
  $$PlaylistsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> playlistItemsRefs<T extends Object>(
    Expression<T> Function($$PlaylistItemsTableAnnotationComposer a) f,
  ) {
    final $$PlaylistItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playlistItems,
      getReferencedColumn: (t) => t.playlistId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaylistItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.playlistItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlaylistsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlaylistsTable,
          Playlist,
          $$PlaylistsTableFilterComposer,
          $$PlaylistsTableOrderingComposer,
          $$PlaylistsTableAnnotationComposer,
          $$PlaylistsTableCreateCompanionBuilder,
          $$PlaylistsTableUpdateCompanionBuilder,
          (Playlist, $$PlaylistsTableReferences),
          Playlist,
          PrefetchHooks Function({bool playlistItemsRefs})
        > {
  $$PlaylistsTableTableManager(_$AppDatabase db, $PlaylistsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PlaylistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PlaylistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaylistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlaylistsCompanion(
                id: id,
                name: name,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => PlaylistsCompanion.insert(
                id: id,
                name: name,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlaylistsTable, Playlist>(table),
                  $$PlaylistsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({playlistItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (playlistItemsRefs) db.playlistItems],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (playlistItemsRefs)
                    await $_getPrefetchedDataByColumns<
                      Playlist,
                      $PlaylistsTable,
                      PlaylistItem,
                      $PlaylistItemsTable
                    >(
                      currentTable: table,
                      referencedTable: $$PlaylistsTableReferences._playlistItemsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$PlaylistsTableReferences(db, table, p0).playlistItemsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'playlist_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PlaylistsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlaylistsTable,
      Playlist,
      $$PlaylistsTableFilterComposer,
      $$PlaylistsTableOrderingComposer,
      $$PlaylistsTableAnnotationComposer,
      $$PlaylistsTableCreateCompanionBuilder,
      $$PlaylistsTableUpdateCompanionBuilder,
      (Playlist, $$PlaylistsTableReferences),
      Playlist,
      PrefetchHooks Function({bool playlistItemsRefs})
    >;
typedef $$PlaylistItemsTableCreateCompanionBuilder = PlaylistItemsCompanion Function({
  required String itemId,
  required String playlistId,
  required String trackId,
  required int position,
  Value<int> rowid,
});
typedef $$PlaylistItemsTableUpdateCompanionBuilder = PlaylistItemsCompanion Function({
  Value<String> itemId,
  Value<String> playlistId,
  Value<String> trackId,
  Value<int> position,
  Value<int> rowid,
});

final class $$PlaylistItemsTableReferences
    extends BaseReferences<_$AppDatabase, $PlaylistItemsTable, PlaylistItem> {
  $$PlaylistItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PlaylistsTable _playlistIdTable(_$AppDatabase db) =>
      db.playlists.createAlias('playlist_items__playlist_id__playlists__id');

  $$PlaylistsTableProcessedTableManager get playlistId {
    final $_column = $_itemColumn<String>('playlist_id')!;

    final manager = $$PlaylistsTableTableManager(
      $_db,
      $_db.playlists,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_playlistIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $TracksTable _trackIdTable(_$AppDatabase db) =>
      db.tracks.createAlias('playlist_items__track_id__tracks__id');

  $$TracksTableProcessedTableManager get trackId {
    final $_column = $_itemColumn<String>('track_id')!;

    final manager = $$TracksTableTableManager(
      $_db,
      $_db.tracks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PlaylistItemsTableFilterComposer extends Composer<_$AppDatabase, $PlaylistItemsTable> {
  $$PlaylistItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnFilters(column));

  $$PlaylistsTableFilterComposer get playlistId {
    final $$PlaylistsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playlistId,
      referencedTable: $db.playlists,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaylistsTableFilterComposer(
            $db: $db,
            $table: $db.playlists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TracksTableFilterComposer get trackId {
    final $$TracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableFilterComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaylistItemsTableOrderingComposer extends Composer<_$AppDatabase, $PlaylistItemsTable> {
  $$PlaylistItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnOrderings(column));

  $$PlaylistsTableOrderingComposer get playlistId {
    final $$PlaylistsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playlistId,
      referencedTable: $db.playlists,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaylistsTableOrderingComposer(
            $db: $db,
            $table: $db.playlists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TracksTableOrderingComposer get trackId {
    final $$TracksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableOrderingComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaylistItemsTableAnnotationComposer extends Composer<_$AppDatabase, $PlaylistItemsTable> {
  $$PlaylistItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  $$PlaylistsTableAnnotationComposer get playlistId {
    final $$PlaylistsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playlistId,
      referencedTable: $db.playlists,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaylistsTableAnnotationComposer(
            $db: $db,
            $table: $db.playlists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TracksTableAnnotationComposer get trackId {
    final $$TracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableAnnotationComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaylistItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlaylistItemsTable,
          PlaylistItem,
          $$PlaylistItemsTableFilterComposer,
          $$PlaylistItemsTableOrderingComposer,
          $$PlaylistItemsTableAnnotationComposer,
          $$PlaylistItemsTableCreateCompanionBuilder,
          $$PlaylistItemsTableUpdateCompanionBuilder,
          (PlaylistItem, $$PlaylistItemsTableReferences),
          PlaylistItem,
          PrefetchHooks Function({bool playlistId, bool trackId})
        > {
  $$PlaylistItemsTableTableManager(_$AppDatabase db, $PlaylistItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PlaylistItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaylistItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaylistItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> itemId = const Value.absent(),
                Value<String> playlistId = const Value.absent(),
                Value<String> trackId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlaylistItemsCompanion(
                itemId: itemId,
                playlistId: playlistId,
                trackId: trackId,
                position: position,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String itemId,
                required String playlistId,
                required String trackId,
                required int position,
                Value<int> rowid = const Value.absent(),
              }) => PlaylistItemsCompanion.insert(
                itemId: itemId,
                playlistId: playlistId,
                trackId: trackId,
                position: position,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlaylistItemsTable, PlaylistItem>(table),
                  $$PlaylistItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({playlistId = false, trackId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (playlistId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.playlistId,
                        referencedTable: $$PlaylistItemsTableReferences._playlistIdTable(db),
                        referencedColumn: $$PlaylistItemsTableReferences._playlistIdTable(db).id,
                      ) as T;
                    }
                    if (trackId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.trackId,
                        referencedTable: $$PlaylistItemsTableReferences._trackIdTable(db),
                        referencedColumn: $$PlaylistItemsTableReferences._trackIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PlaylistItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlaylistItemsTable,
      PlaylistItem,
      $$PlaylistItemsTableFilterComposer,
      $$PlaylistItemsTableOrderingComposer,
      $$PlaylistItemsTableAnnotationComposer,
      $$PlaylistItemsTableCreateCompanionBuilder,
      $$PlaylistItemsTableUpdateCompanionBuilder,
      (PlaylistItem, $$PlaylistItemsTableReferences),
      PlaylistItem,
      PrefetchHooks Function({bool playlistId, bool trackId})
    >;
typedef $$PlayHistoryTableCreateCompanionBuilder = PlayHistoryCompanion Function({
  Value<int> id,
  required String trackId,
  required int playedAt,
  Value<int> listenedMs,
});
typedef $$PlayHistoryTableUpdateCompanionBuilder = PlayHistoryCompanion Function({
  Value<int> id,
  Value<String> trackId,
  Value<int> playedAt,
  Value<int> listenedMs,
});

final class $$PlayHistoryTableReferences
    extends BaseReferences<_$AppDatabase, $PlayHistoryTable, PlayHistoryRow> {
  $$PlayHistoryTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TracksTable _trackIdTable(_$AppDatabase db) =>
      db.tracks.createAlias('play_history__track_id__tracks__id');

  $$TracksTableProcessedTableManager get trackId {
    final $_column = $_itemColumn<String>('track_id')!;

    final manager = $$TracksTableTableManager(
      $_db,
      $_db.tracks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PlayHistoryTableFilterComposer extends Composer<_$AppDatabase, $PlayHistoryTable> {
  $$PlayHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get playedAt =>
      $composableBuilder(column: $table.playedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get listenedMs =>
      $composableBuilder(column: $table.listenedMs, builder: (column) => ColumnFilters(column));

  $$TracksTableFilterComposer get trackId {
    final $$TracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableFilterComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlayHistoryTableOrderingComposer extends Composer<_$AppDatabase, $PlayHistoryTable> {
  $$PlayHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get playedAt =>
      $composableBuilder(column: $table.playedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get listenedMs =>
      $composableBuilder(column: $table.listenedMs, builder: (column) => ColumnOrderings(column));

  $$TracksTableOrderingComposer get trackId {
    final $$TracksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableOrderingComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlayHistoryTableAnnotationComposer extends Composer<_$AppDatabase, $PlayHistoryTable> {
  $$PlayHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get playedAt =>
      $composableBuilder(column: $table.playedAt, builder: (column) => column);

  GeneratedColumn<int> get listenedMs =>
      $composableBuilder(column: $table.listenedMs, builder: (column) => column);

  $$TracksTableAnnotationComposer get trackId {
    final $$TracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableAnnotationComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlayHistoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlayHistoryTable,
          PlayHistoryRow,
          $$PlayHistoryTableFilterComposer,
          $$PlayHistoryTableOrderingComposer,
          $$PlayHistoryTableAnnotationComposer,
          $$PlayHistoryTableCreateCompanionBuilder,
          $$PlayHistoryTableUpdateCompanionBuilder,
          (PlayHistoryRow, $$PlayHistoryTableReferences),
          PlayHistoryRow,
          PrefetchHooks Function({bool trackId})
        > {
  $$PlayHistoryTableTableManager(_$AppDatabase db, $PlayHistoryTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PlayHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PlayHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlayHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> trackId = const Value.absent(),
                Value<int> playedAt = const Value.absent(),
                Value<int> listenedMs = const Value.absent(),
              }) => PlayHistoryCompanion(
                id: id,
                trackId: trackId,
                playedAt: playedAt,
                listenedMs: listenedMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String trackId,
                required int playedAt,
                Value<int> listenedMs = const Value.absent(),
              }) => PlayHistoryCompanion.insert(
                id: id,
                trackId: trackId,
                playedAt: playedAt,
                listenedMs: listenedMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlayHistoryTable, PlayHistoryRow>(table),
                  $$PlayHistoryTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trackId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (trackId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.trackId,
                        referencedTable: $$PlayHistoryTableReferences._trackIdTable(db),
                        referencedColumn: $$PlayHistoryTableReferences._trackIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PlayHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlayHistoryTable,
      PlayHistoryRow,
      $$PlayHistoryTableFilterComposer,
      $$PlayHistoryTableOrderingComposer,
      $$PlayHistoryTableAnnotationComposer,
      $$PlayHistoryTableCreateCompanionBuilder,
      $$PlayHistoryTableUpdateCompanionBuilder,
      (PlayHistoryRow, $$PlayHistoryTableReferences),
      PlayHistoryRow,
      PrefetchHooks Function({bool trackId})
    >;
typedef $$GenreOverridesTableCreateCompanionBuilder = GenreOverridesCompanion Function({
  required String trackId,
  required String genreId,
  required int createdAt,
  Value<int> rowid,
});
typedef $$GenreOverridesTableUpdateCompanionBuilder = GenreOverridesCompanion Function({
  Value<String> trackId,
  Value<String> genreId,
  Value<int> createdAt,
  Value<int> rowid,
});

final class $$GenreOverridesTableReferences
    extends BaseReferences<_$AppDatabase, $GenreOverridesTable, GenreOverride> {
  $$GenreOverridesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TracksTable _trackIdTable(_$AppDatabase db) =>
      db.tracks.createAlias('genre_overrides__track_id__tracks__id');

  $$TracksTableProcessedTableManager get trackId {
    final $_column = $_itemColumn<String>('track_id')!;

    final manager = $$TracksTableTableManager(
      $_db,
      $_db.tracks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $GenresTable _genreIdTable(_$AppDatabase db) =>
      db.genres.createAlias('genre_overrides__genre_id__genres__id');

  $$GenresTableProcessedTableManager get genreId {
    final $_column = $_itemColumn<String>('genre_id')!;

    final manager = $$GenresTableTableManager(
      $_db,
      $_db.genres,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_genreIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$GenreOverridesTableFilterComposer extends Composer<_$AppDatabase, $GenreOverridesTable> {
  $$GenreOverridesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$TracksTableFilterComposer get trackId {
    final $$TracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableFilterComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableFilterComposer get genreId {
    final $$GenresTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableFilterComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GenreOverridesTableOrderingComposer extends Composer<_$AppDatabase, $GenreOverridesTable> {
  $$GenreOverridesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$TracksTableOrderingComposer get trackId {
    final $$TracksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableOrderingComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableOrderingComposer get genreId {
    final $$GenresTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableOrderingComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GenreOverridesTableAnnotationComposer
    extends Composer<_$AppDatabase, $GenreOverridesTable> {
  $$GenreOverridesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$TracksTableAnnotationComposer get trackId {
    final $$TracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableAnnotationComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableAnnotationComposer get genreId {
    final $$GenresTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableAnnotationComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GenreOverridesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GenreOverridesTable,
          GenreOverride,
          $$GenreOverridesTableFilterComposer,
          $$GenreOverridesTableOrderingComposer,
          $$GenreOverridesTableAnnotationComposer,
          $$GenreOverridesTableCreateCompanionBuilder,
          $$GenreOverridesTableUpdateCompanionBuilder,
          (GenreOverride, $$GenreOverridesTableReferences),
          GenreOverride,
          PrefetchHooks Function({bool trackId, bool genreId})
        > {
  $$GenreOverridesTableTableManager(_$AppDatabase db, $GenreOverridesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GenreOverridesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GenreOverridesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GenreOverridesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> trackId = const Value.absent(),
                Value<String> genreId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GenreOverridesCompanion(
                trackId: trackId,
                genreId: genreId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String trackId,
                required String genreId,
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => GenreOverridesCompanion.insert(
                trackId: trackId,
                genreId: genreId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GenreOverridesTable, GenreOverride>(table),
                  $$GenreOverridesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trackId = false, genreId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (trackId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.trackId,
                        referencedTable: $$GenreOverridesTableReferences._trackIdTable(db),
                        referencedColumn: $$GenreOverridesTableReferences._trackIdTable(db).id,
                      ) as T;
                    }
                    if (genreId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.genreId,
                        referencedTable: $$GenreOverridesTableReferences._genreIdTable(db),
                        referencedColumn: $$GenreOverridesTableReferences._genreIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$GenreOverridesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GenreOverridesTable,
      GenreOverride,
      $$GenreOverridesTableFilterComposer,
      $$GenreOverridesTableOrderingComposer,
      $$GenreOverridesTableAnnotationComposer,
      $$GenreOverridesTableCreateCompanionBuilder,
      $$GenreOverridesTableUpdateCompanionBuilder,
      (GenreOverride, $$GenreOverridesTableReferences),
      GenreOverride,
      PrefetchHooks Function({bool trackId, bool genreId})
    >;
typedef $$GenreAliasesTableCreateCompanionBuilder = GenreAliasesCompanion Function({
  required String alias,
  required String genreId,
  Value<int> rowid,
});
typedef $$GenreAliasesTableUpdateCompanionBuilder = GenreAliasesCompanion Function({
  Value<String> alias,
  Value<String> genreId,
  Value<int> rowid,
});

final class $$GenreAliasesTableReferences
    extends BaseReferences<_$AppDatabase, $GenreAliasesTable, GenreAliase> {
  $$GenreAliasesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $GenresTable _genreIdTable(_$AppDatabase db) =>
      db.genres.createAlias('genre_aliases__genre_id__genres__id');

  $$GenresTableProcessedTableManager get genreId {
    final $_column = $_itemColumn<String>('genre_id')!;

    final manager = $$GenresTableTableManager(
      $_db,
      $_db.genres,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_genreIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$GenreAliasesTableFilterComposer extends Composer<_$AppDatabase, $GenreAliasesTable> {
  $$GenreAliasesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get alias =>
      $composableBuilder(column: $table.alias, builder: (column) => ColumnFilters(column));

  $$GenresTableFilterComposer get genreId {
    final $$GenresTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableFilterComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GenreAliasesTableOrderingComposer extends Composer<_$AppDatabase, $GenreAliasesTable> {
  $$GenreAliasesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get alias =>
      $composableBuilder(column: $table.alias, builder: (column) => ColumnOrderings(column));

  $$GenresTableOrderingComposer get genreId {
    final $$GenresTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableOrderingComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GenreAliasesTableAnnotationComposer extends Composer<_$AppDatabase, $GenreAliasesTable> {
  $$GenreAliasesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get alias =>
      $composableBuilder(column: $table.alias, builder: (column) => column);

  $$GenresTableAnnotationComposer get genreId {
    final $$GenresTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableAnnotationComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GenreAliasesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GenreAliasesTable,
          GenreAliase,
          $$GenreAliasesTableFilterComposer,
          $$GenreAliasesTableOrderingComposer,
          $$GenreAliasesTableAnnotationComposer,
          $$GenreAliasesTableCreateCompanionBuilder,
          $$GenreAliasesTableUpdateCompanionBuilder,
          (GenreAliase, $$GenreAliasesTableReferences),
          GenreAliase,
          PrefetchHooks Function({bool genreId})
        > {
  $$GenreAliasesTableTableManager(_$AppDatabase db, $GenreAliasesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$GenreAliasesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$GenreAliasesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GenreAliasesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> alias = const Value.absent(),
            Value<String> genreId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => GenreAliasesCompanion(alias: alias, genreId: genreId, rowid: rowid),
          createCompanionCallback: ({
            required String alias,
            required String genreId,
            Value<int> rowid = const Value.absent(),
          }) => GenreAliasesCompanion.insert(alias: alias, genreId: genreId, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GenreAliasesTable, GenreAliase>(table),
                  $$GenreAliasesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({genreId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (genreId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.genreId,
                        referencedTable: $$GenreAliasesTableReferences._genreIdTable(db),
                        referencedColumn: $$GenreAliasesTableReferences._genreIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$GenreAliasesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GenreAliasesTable,
      GenreAliase,
      $$GenreAliasesTableFilterComposer,
      $$GenreAliasesTableOrderingComposer,
      $$GenreAliasesTableAnnotationComposer,
      $$GenreAliasesTableCreateCompanionBuilder,
      $$GenreAliasesTableUpdateCompanionBuilder,
      (GenreAliase, $$GenreAliasesTableReferences),
      GenreAliase,
      PrefetchHooks Function({bool genreId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SettingsEntriesTableTableManager get settingsEntries =>
      $$SettingsEntriesTableTableManager(_db, _db.settingsEntries);
  $$SourcesTableTableManager get sources => $$SourcesTableTableManager(_db, _db.sources);
  $$ArtistsTableTableManager get artists => $$ArtistsTableTableManager(_db, _db.artists);
  $$TracksTableTableManager get tracks => $$TracksTableTableManager(_db, _db.tracks);
  $$AudioFilesTableTableManager get audioFiles =>
      $$AudioFilesTableTableManager(_db, _db.audioFiles);
  $$GenresTableTableManager get genres => $$GenresTableTableManager(_db, _db.genres);
  $$TrackGenresTableTableManager get trackGenres =>
      $$TrackGenresTableTableManager(_db, _db.trackGenres);
  $$TrackGenreTagsTableTableManager get trackGenreTags =>
      $$TrackGenreTagsTableTableManager(_db, _db.trackGenreTags);
  $$ScanJobsTableTableManager get scanJobs => $$ScanJobsTableTableManager(_db, _db.scanJobs);
  $$PlaybackSnapshotsTableTableManager get playbackSnapshots =>
      $$PlaybackSnapshotsTableTableManager(_db, _db.playbackSnapshots);
  $$FavoritesTableTableManager get favorites => $$FavoritesTableTableManager(_db, _db.favorites);
  $$PlaylistsTableTableManager get playlists => $$PlaylistsTableTableManager(_db, _db.playlists);
  $$PlaylistItemsTableTableManager get playlistItems =>
      $$PlaylistItemsTableTableManager(_db, _db.playlistItems);
  $$PlayHistoryTableTableManager get playHistory =>
      $$PlayHistoryTableTableManager(_db, _db.playHistory);
  $$GenreOverridesTableTableManager get genreOverrides =>
      $$GenreOverridesTableTableManager(_db, _db.genreOverrides);
  $$GenreAliasesTableTableManager get genreAliases =>
      $$GenreAliasesTableTableManager(_db, _db.genreAliases);
}
