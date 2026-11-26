// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SitesTable extends Sites with TableInfo<$SitesTable, SiteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SitesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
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
  static const VerificationMeta _addressMeta = const VerificationMeta('address');
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, orgId, name, address];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sites';
  @override
  VerificationContext validateIntegrity(Insertable<SiteRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(_orgIdMeta, orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta));
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('address')) {
      context.handle(_addressMeta, address.isAcceptableOrUnknown(data['address']!, _addressMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SiteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SiteRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      ),
    );
  }

  @override
  $SitesTable createAlias(String alias) {
    return $SitesTable(attachedDatabase, alias);
  }
}

class SiteRow extends DataClass implements Insertable<SiteRow> {
  final String id;
  final String orgId;
  final String name;
  final String? address;
  const SiteRow({required this.id, required this.orgId, required this.name, this.address});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || address != null) {
      map['address'] = Variable<String>(address);
    }
    return map;
  }

  SitesCompanion toCompanion(bool nullToAbsent) {
    return SitesCompanion(
      id: Value(id),
      orgId: Value(orgId),
      name: Value(name),
      address: address == null && nullToAbsent ? const Value.absent() : Value(address),
    );
  }

  factory SiteRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SiteRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      name: serializer.fromJson<String>(json['name']),
      address: serializer.fromJson<String?>(json['address']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'name': serializer.toJson<String>(name),
      'address': serializer.toJson<String?>(address),
    };
  }

  SiteRow copyWith({
    String? id,
    String? orgId,
    String? name,
    Value<String?> address = const Value.absent(),
  }) => SiteRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    name: name ?? this.name,
    address: address.present ? address.value : this.address,
  );
  SiteRow copyWithCompanion(SitesCompanion data) {
    return SiteRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      name: data.name.present ? data.name.value : this.name,
      address: data.address.present ? data.address.value : this.address,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SiteRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('name: $name, ')
          ..write('address: $address')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, orgId, name, address);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SiteRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.name == this.name &&
          other.address == this.address);
}

class SitesCompanion extends UpdateCompanion<SiteRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> name;
  final Value<String?> address;
  final Value<int> rowid;
  const SitesCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.name = const Value.absent(),
    this.address = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SitesCompanion.insert({
    required String id,
    required String orgId,
    required String name,
    this.address = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       name = Value(name);
  static Insertable<SiteRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? name,
    Expression<String>? address,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (name != null) 'name': name,
      if (address != null) 'address': address,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SitesCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? name,
    Value<String?>? address,
    Value<int>? rowid,
  }) {
    return SitesCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      name: name ?? this.name,
      address: address ?? this.address,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SitesCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FormsTable extends Forms with TableInfo<$FormsTable, FormRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FormsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _formIdMeta = const VerificationMeta('formId');
  @override
  late final GeneratedColumn<String> formId = GeneratedColumn<String>(
    'form_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionIdMeta = const VerificationMeta('versionId');
  @override
  late final GeneratedColumn<String> versionId = GeneratedColumn<String>(
    'version_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  static const VerificationMeta _definitionMeta = const VerificationMeta('definition');
  @override
  late final GeneratedColumn<String> definition = GeneratedColumn<String>(
    'definition',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _publishedAtMeta = const VerificationMeta('publishedAt');
  @override
  late final GeneratedColumn<DateTime> publishedAt = GeneratedColumn<DateTime>(
    'published_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    formId,
    orgId,
    versionId,
    version,
    title,
    definition,
    publishedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'forms';
  @override
  VerificationContext validateIntegrity(Insertable<FormRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('form_id')) {
      context.handle(_formIdMeta, formId.isAcceptableOrUnknown(data['form_id']!, _formIdMeta));
    } else if (isInserting) {
      context.missing(_formIdMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(_orgIdMeta, orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta));
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('version_id')) {
      context.handle(
        _versionIdMeta,
        versionId.isAcceptableOrUnknown(data['version_id']!, _versionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_versionIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('definition')) {
      context.handle(
        _definitionMeta,
        definition.isAcceptableOrUnknown(data['definition']!, _definitionMeta),
      );
    } else if (isInserting) {
      context.missing(_definitionMeta);
    }
    if (data.containsKey('published_at')) {
      context.handle(
        _publishedAtMeta,
        publishedAt.isAcceptableOrUnknown(data['published_at']!, _publishedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_publishedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {formId};
  @override
  FormRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FormRow(
      formId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}form_id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      versionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      definition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}definition'],
      )!,
      publishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}published_at'],
      )!,
    );
  }

  @override
  $FormsTable createAlias(String alias) {
    return $FormsTable(attachedDatabase, alias);
  }
}

class FormRow extends DataClass implements Insertable<FormRow> {
  final String formId;
  final String orgId;
  final String versionId;
  final int version;
  final String title;

  /// The FormDefinition as JSON text (parsed with audit_core when used).
  final String definition;
  final DateTime publishedAt;
  const FormRow({
    required this.formId,
    required this.orgId,
    required this.versionId,
    required this.version,
    required this.title,
    required this.definition,
    required this.publishedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['form_id'] = Variable<String>(formId);
    map['org_id'] = Variable<String>(orgId);
    map['version_id'] = Variable<String>(versionId);
    map['version'] = Variable<int>(version);
    map['title'] = Variable<String>(title);
    map['definition'] = Variable<String>(definition);
    map['published_at'] = Variable<DateTime>(publishedAt);
    return map;
  }

  FormsCompanion toCompanion(bool nullToAbsent) {
    return FormsCompanion(
      formId: Value(formId),
      orgId: Value(orgId),
      versionId: Value(versionId),
      version: Value(version),
      title: Value(title),
      definition: Value(definition),
      publishedAt: Value(publishedAt),
    );
  }

  factory FormRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FormRow(
      formId: serializer.fromJson<String>(json['formId']),
      orgId: serializer.fromJson<String>(json['orgId']),
      versionId: serializer.fromJson<String>(json['versionId']),
      version: serializer.fromJson<int>(json['version']),
      title: serializer.fromJson<String>(json['title']),
      definition: serializer.fromJson<String>(json['definition']),
      publishedAt: serializer.fromJson<DateTime>(json['publishedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'formId': serializer.toJson<String>(formId),
      'orgId': serializer.toJson<String>(orgId),
      'versionId': serializer.toJson<String>(versionId),
      'version': serializer.toJson<int>(version),
      'title': serializer.toJson<String>(title),
      'definition': serializer.toJson<String>(definition),
      'publishedAt': serializer.toJson<DateTime>(publishedAt),
    };
  }

  FormRow copyWith({
    String? formId,
    String? orgId,
    String? versionId,
    int? version,
    String? title,
    String? definition,
    DateTime? publishedAt,
  }) => FormRow(
    formId: formId ?? this.formId,
    orgId: orgId ?? this.orgId,
    versionId: versionId ?? this.versionId,
    version: version ?? this.version,
    title: title ?? this.title,
    definition: definition ?? this.definition,
    publishedAt: publishedAt ?? this.publishedAt,
  );
  FormRow copyWithCompanion(FormsCompanion data) {
    return FormRow(
      formId: data.formId.present ? data.formId.value : this.formId,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      versionId: data.versionId.present ? data.versionId.value : this.versionId,
      version: data.version.present ? data.version.value : this.version,
      title: data.title.present ? data.title.value : this.title,
      definition: data.definition.present ? data.definition.value : this.definition,
      publishedAt: data.publishedAt.present ? data.publishedAt.value : this.publishedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FormRow(')
          ..write('formId: $formId, ')
          ..write('orgId: $orgId, ')
          ..write('versionId: $versionId, ')
          ..write('version: $version, ')
          ..write('title: $title, ')
          ..write('definition: $definition, ')
          ..write('publishedAt: $publishedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(formId, orgId, versionId, version, title, definition, publishedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FormRow &&
          other.formId == this.formId &&
          other.orgId == this.orgId &&
          other.versionId == this.versionId &&
          other.version == this.version &&
          other.title == this.title &&
          other.definition == this.definition &&
          other.publishedAt == this.publishedAt);
}

class FormsCompanion extends UpdateCompanion<FormRow> {
  final Value<String> formId;
  final Value<String> orgId;
  final Value<String> versionId;
  final Value<int> version;
  final Value<String> title;
  final Value<String> definition;
  final Value<DateTime> publishedAt;
  final Value<int> rowid;
  const FormsCompanion({
    this.formId = const Value.absent(),
    this.orgId = const Value.absent(),
    this.versionId = const Value.absent(),
    this.version = const Value.absent(),
    this.title = const Value.absent(),
    this.definition = const Value.absent(),
    this.publishedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FormsCompanion.insert({
    required String formId,
    required String orgId,
    required String versionId,
    required int version,
    required String title,
    required String definition,
    required DateTime publishedAt,
    this.rowid = const Value.absent(),
  }) : formId = Value(formId),
       orgId = Value(orgId),
       versionId = Value(versionId),
       version = Value(version),
       title = Value(title),
       definition = Value(definition),
       publishedAt = Value(publishedAt);
  static Insertable<FormRow> custom({
    Expression<String>? formId,
    Expression<String>? orgId,
    Expression<String>? versionId,
    Expression<int>? version,
    Expression<String>? title,
    Expression<String>? definition,
    Expression<DateTime>? publishedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (formId != null) 'form_id': formId,
      if (orgId != null) 'org_id': orgId,
      if (versionId != null) 'version_id': versionId,
      if (version != null) 'version': version,
      if (title != null) 'title': title,
      if (definition != null) 'definition': definition,
      if (publishedAt != null) 'published_at': publishedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FormsCompanion copyWith({
    Value<String>? formId,
    Value<String>? orgId,
    Value<String>? versionId,
    Value<int>? version,
    Value<String>? title,
    Value<String>? definition,
    Value<DateTime>? publishedAt,
    Value<int>? rowid,
  }) {
    return FormsCompanion(
      formId: formId ?? this.formId,
      orgId: orgId ?? this.orgId,
      versionId: versionId ?? this.versionId,
      version: version ?? this.version,
      title: title ?? this.title,
      definition: definition ?? this.definition,
      publishedAt: publishedAt ?? this.publishedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (formId.present) {
      map['form_id'] = Variable<String>(formId.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (versionId.present) {
      map['version_id'] = Variable<String>(versionId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (definition.present) {
      map['definition'] = Variable<String>(definition.value);
    }
    if (publishedAt.present) {
      map['published_at'] = Variable<DateTime>(publishedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FormsCompanion(')
          ..write('formId: $formId, ')
          ..write('orgId: $orgId, ')
          ..write('versionId: $versionId, ')
          ..write('version: $version, ')
          ..write('title: $title, ')
          ..write('definition: $definition, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $KvEntriesTable extends KvEntries with TableInfo<$KvEntriesTable, KvRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KvEntriesTable(this.attachedDatabase, [this._alias]);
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
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kv_entries';
  @override
  VerificationContext validateIntegrity(Insertable<KvRow> instance, {bool isInserting = false}) {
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  KvRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KvRow(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $KvEntriesTable createAlias(String alias) {
    return $KvEntriesTable(attachedDatabase, alias);
  }
}

class KvRow extends DataClass implements Insertable<KvRow> {
  final String key;
  final String value;
  const KvRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  KvEntriesCompanion toCompanion(bool nullToAbsent) {
    return KvEntriesCompanion(key: Value(key), value: Value(value));
  }

  factory KvRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KvRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  KvRow copyWith({String? key, String? value}) =>
      KvRow(key: key ?? this.key, value: value ?? this.value);
  KvRow copyWithCompanion(KvEntriesCompanion data) {
    return KvRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KvRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KvRow && other.key == this.key && other.value == this.value);
}

class KvEntriesCompanion extends UpdateCompanion<KvRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const KvEntriesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KvEntriesCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<KvRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KvEntriesCompanion copyWith({Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return KvEntriesCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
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
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KvEntriesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AuditsTable extends Audits with TableInfo<$AuditsTable, AuditRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AuditsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formIdMeta = const VerificationMeta('formId');
  @override
  late final GeneratedColumn<String> formId = GeneratedColumn<String>(
    'form_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formVersionIdMeta = const VerificationMeta('formVersionId');
  @override
  late final GeneratedColumn<String> formVersionId = GeneratedColumn<String>(
    'form_version_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formTitleMeta = const VerificationMeta('formTitle');
  @override
  late final GeneratedColumn<String> formTitle = GeneratedColumn<String>(
    'form_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _definitionMeta = const VerificationMeta('definition');
  @override
  late final GeneratedColumn<String> definition = GeneratedColumn<String>(
    'definition',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _siteIdMeta = const VerificationMeta('siteId');
  @override
  late final GeneratedColumn<String> siteId = GeneratedColumn<String>(
    'site_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _siteNameMeta = const VerificationMeta('siteName');
  @override
  late final GeneratedColumn<String> siteName = GeneratedColumn<String>(
    'site_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _answersMeta = const VerificationMeta('answers');
  @override
  late final GeneratedColumn<String> answers = GeneratedColumn<String>(
    'answers',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _evidenceMeta = const VerificationMeta('evidence');
  @override
  late final GeneratedColumn<String> evidence = GeneratedColumn<String>(
    'evidence',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _scorePercentMeta = const VerificationMeta('scorePercent');
  @override
  late final GeneratedColumn<double> scorePercent = GeneratedColumn<double>(
    'score_percent',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gradeLabelMeta = const VerificationMeta('gradeLabel');
  @override
  late final GeneratedColumn<String> gradeLabel = GeneratedColumn<String>(
    'grade_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gradeColorMeta = const VerificationMeta('gradeColor');
  @override
  late final GeneratedColumn<String> gradeColor = GeneratedColumn<String>(
    'grade_color',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _autoFailedMeta = const VerificationMeta('autoFailed');
  @override
  late final GeneratedColumn<bool> autoFailed = GeneratedColumn<bool>(
    'auto_failed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("auto_failed" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta('createdBy');
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByNameMeta = const VerificationMeta('createdByName');
  @override
  late final GeneratedColumn<String> createdByName = GeneratedColumn<String>(
    'created_by_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _submittedAtMeta = const VerificationMeta('submittedAt');
  @override
  late final GeneratedColumn<DateTime> submittedAt = GeneratedColumn<DateTime>(
    'submitted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("dirty" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta('serverUpdatedAt');
  @override
  late final GeneratedColumn<String> serverUpdatedAt = GeneratedColumn<String>(
    'server_updated_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncErrorMeta = const VerificationMeta('syncError');
  @override
  late final GeneratedColumn<String> syncError = GeneratedColumn<String>(
    'sync_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    formId,
    formVersionId,
    formTitle,
    definition,
    siteId,
    siteName,
    status,
    answers,
    evidence,
    scorePercent,
    gradeLabel,
    gradeColor,
    autoFailed,
    createdBy,
    createdByName,
    startedAt,
    updatedAt,
    submittedAt,
    dirty,
    serverUpdatedAt,
    syncError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audits';
  @override
  VerificationContext validateIntegrity(Insertable<AuditRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(_orgIdMeta, orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta));
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('form_id')) {
      context.handle(_formIdMeta, formId.isAcceptableOrUnknown(data['form_id']!, _formIdMeta));
    } else if (isInserting) {
      context.missing(_formIdMeta);
    }
    if (data.containsKey('form_version_id')) {
      context.handle(
        _formVersionIdMeta,
        formVersionId.isAcceptableOrUnknown(data['form_version_id']!, _formVersionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_formVersionIdMeta);
    }
    if (data.containsKey('form_title')) {
      context.handle(
        _formTitleMeta,
        formTitle.isAcceptableOrUnknown(data['form_title']!, _formTitleMeta),
      );
    } else if (isInserting) {
      context.missing(_formTitleMeta);
    }
    if (data.containsKey('definition')) {
      context.handle(
        _definitionMeta,
        definition.isAcceptableOrUnknown(data['definition']!, _definitionMeta),
      );
    } else if (isInserting) {
      context.missing(_definitionMeta);
    }
    if (data.containsKey('site_id')) {
      context.handle(_siteIdMeta, siteId.isAcceptableOrUnknown(data['site_id']!, _siteIdMeta));
    }
    if (data.containsKey('site_name')) {
      context.handle(
        _siteNameMeta,
        siteName.isAcceptableOrUnknown(data['site_name']!, _siteNameMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('answers')) {
      context.handle(_answersMeta, answers.isAcceptableOrUnknown(data['answers']!, _answersMeta));
    }
    if (data.containsKey('evidence')) {
      context.handle(
        _evidenceMeta,
        evidence.isAcceptableOrUnknown(data['evidence']!, _evidenceMeta),
      );
    }
    if (data.containsKey('score_percent')) {
      context.handle(
        _scorePercentMeta,
        scorePercent.isAcceptableOrUnknown(data['score_percent']!, _scorePercentMeta),
      );
    }
    if (data.containsKey('grade_label')) {
      context.handle(
        _gradeLabelMeta,
        gradeLabel.isAcceptableOrUnknown(data['grade_label']!, _gradeLabelMeta),
      );
    }
    if (data.containsKey('grade_color')) {
      context.handle(
        _gradeColorMeta,
        gradeColor.isAcceptableOrUnknown(data['grade_color']!, _gradeColorMeta),
      );
    }
    if (data.containsKey('auto_failed')) {
      context.handle(
        _autoFailedMeta,
        autoFailed.isAcceptableOrUnknown(data['auto_failed']!, _autoFailedMeta),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('created_by_name')) {
      context.handle(
        _createdByNameMeta,
        createdByName.isAcceptableOrUnknown(data['created_by_name']!, _createdByNameMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByNameMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('submitted_at')) {
      context.handle(
        _submittedAtMeta,
        submittedAt.isAcceptableOrUnknown(data['submitted_at']!, _submittedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(_dirtyMeta, dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta));
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(data['server_updated_at']!, _serverUpdatedAtMeta),
      );
    }
    if (data.containsKey('sync_error')) {
      context.handle(
        _syncErrorMeta,
        syncError.isAcceptableOrUnknown(data['sync_error']!, _syncErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AuditRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AuditRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      formId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}form_id'],
      )!,
      formVersionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}form_version_id'],
      )!,
      formTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}form_title'],
      )!,
      definition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}definition'],
      )!,
      siteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}site_id'],
      ),
      siteName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}site_name'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      answers: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answers'],
      )!,
      evidence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}evidence'],
      )!,
      scorePercent: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}score_percent'],
      ),
      gradeLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}grade_label'],
      ),
      gradeColor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}grade_color'],
      ),
      autoFailed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}auto_failed'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      createdByName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by_name'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      submittedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}submitted_at'],
      ),
      dirty: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}dirty'])!,
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_updated_at'],
      ),
      syncError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_error'],
      ),
    );
  }

  @override
  $AuditsTable createAlias(String alias) {
    return $AuditsTable(attachedDatabase, alias);
  }
}

class AuditRow extends DataClass implements Insertable<AuditRow> {
  /// A UUID made on the phone, so an audit can start with no signal and the
  /// server later recognises it (uploading twice can't create two audits).
  final String id;
  final String orgId;
  final String formId;
  final String formVersionId;
  final String formTitle;
  final String definition;
  final String? siteId;
  final String? siteName;

  /// 'in_progress' or 'submitted'.
  final String status;

  /// Answers and evidence as JSON (same shapes as audit_core).
  final String answers;
  final String evidence;
  final double? scorePercent;
  final String? gradeLabel;
  final String? gradeColor;
  final bool autoFailed;
  final String createdBy;
  final String createdByName;
  final DateTime startedAt;
  final DateTime updatedAt;
  final DateTime? submittedAt;

  /// true = has changes the server hasn't received yet (see the sync engine).
  final bool dirty;

  /// The server's `updatedAt` for this audit, sent back when uploading so
  /// the server can spot conflicting edits ("optimistic concurrency").
  final String? serverUpdatedAt;

  /// Why the last upload of this audit failed ('conflict' = needs a choice).
  /// Added in schema 4.
  final String? syncError;
  const AuditRow({
    required this.id,
    required this.orgId,
    required this.formId,
    required this.formVersionId,
    required this.formTitle,
    required this.definition,
    this.siteId,
    this.siteName,
    required this.status,
    required this.answers,
    required this.evidence,
    this.scorePercent,
    this.gradeLabel,
    this.gradeColor,
    required this.autoFailed,
    required this.createdBy,
    required this.createdByName,
    required this.startedAt,
    required this.updatedAt,
    this.submittedAt,
    required this.dirty,
    this.serverUpdatedAt,
    this.syncError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['form_id'] = Variable<String>(formId);
    map['form_version_id'] = Variable<String>(formVersionId);
    map['form_title'] = Variable<String>(formTitle);
    map['definition'] = Variable<String>(definition);
    if (!nullToAbsent || siteId != null) {
      map['site_id'] = Variable<String>(siteId);
    }
    if (!nullToAbsent || siteName != null) {
      map['site_name'] = Variable<String>(siteName);
    }
    map['status'] = Variable<String>(status);
    map['answers'] = Variable<String>(answers);
    map['evidence'] = Variable<String>(evidence);
    if (!nullToAbsent || scorePercent != null) {
      map['score_percent'] = Variable<double>(scorePercent);
    }
    if (!nullToAbsent || gradeLabel != null) {
      map['grade_label'] = Variable<String>(gradeLabel);
    }
    if (!nullToAbsent || gradeColor != null) {
      map['grade_color'] = Variable<String>(gradeColor);
    }
    map['auto_failed'] = Variable<bool>(autoFailed);
    map['created_by'] = Variable<String>(createdBy);
    map['created_by_name'] = Variable<String>(createdByName);
    map['started_at'] = Variable<DateTime>(startedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || submittedAt != null) {
      map['submitted_at'] = Variable<DateTime>(submittedAt);
    }
    map['dirty'] = Variable<bool>(dirty);
    if (!nullToAbsent || serverUpdatedAt != null) {
      map['server_updated_at'] = Variable<String>(serverUpdatedAt);
    }
    if (!nullToAbsent || syncError != null) {
      map['sync_error'] = Variable<String>(syncError);
    }
    return map;
  }

  AuditsCompanion toCompanion(bool nullToAbsent) {
    return AuditsCompanion(
      id: Value(id),
      orgId: Value(orgId),
      formId: Value(formId),
      formVersionId: Value(formVersionId),
      formTitle: Value(formTitle),
      definition: Value(definition),
      siteId: siteId == null && nullToAbsent ? const Value.absent() : Value(siteId),
      siteName: siteName == null && nullToAbsent ? const Value.absent() : Value(siteName),
      status: Value(status),
      answers: Value(answers),
      evidence: Value(evidence),
      scorePercent: scorePercent == null && nullToAbsent
          ? const Value.absent()
          : Value(scorePercent),
      gradeLabel: gradeLabel == null && nullToAbsent ? const Value.absent() : Value(gradeLabel),
      gradeColor: gradeColor == null && nullToAbsent ? const Value.absent() : Value(gradeColor),
      autoFailed: Value(autoFailed),
      createdBy: Value(createdBy),
      createdByName: Value(createdByName),
      startedAt: Value(startedAt),
      updatedAt: Value(updatedAt),
      submittedAt: submittedAt == null && nullToAbsent ? const Value.absent() : Value(submittedAt),
      dirty: Value(dirty),
      serverUpdatedAt: serverUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(serverUpdatedAt),
      syncError: syncError == null && nullToAbsent ? const Value.absent() : Value(syncError),
    );
  }

  factory AuditRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AuditRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      formId: serializer.fromJson<String>(json['formId']),
      formVersionId: serializer.fromJson<String>(json['formVersionId']),
      formTitle: serializer.fromJson<String>(json['formTitle']),
      definition: serializer.fromJson<String>(json['definition']),
      siteId: serializer.fromJson<String?>(json['siteId']),
      siteName: serializer.fromJson<String?>(json['siteName']),
      status: serializer.fromJson<String>(json['status']),
      answers: serializer.fromJson<String>(json['answers']),
      evidence: serializer.fromJson<String>(json['evidence']),
      scorePercent: serializer.fromJson<double?>(json['scorePercent']),
      gradeLabel: serializer.fromJson<String?>(json['gradeLabel']),
      gradeColor: serializer.fromJson<String?>(json['gradeColor']),
      autoFailed: serializer.fromJson<bool>(json['autoFailed']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      createdByName: serializer.fromJson<String>(json['createdByName']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      submittedAt: serializer.fromJson<DateTime?>(json['submittedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
      serverUpdatedAt: serializer.fromJson<String?>(json['serverUpdatedAt']),
      syncError: serializer.fromJson<String?>(json['syncError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'formId': serializer.toJson<String>(formId),
      'formVersionId': serializer.toJson<String>(formVersionId),
      'formTitle': serializer.toJson<String>(formTitle),
      'definition': serializer.toJson<String>(definition),
      'siteId': serializer.toJson<String?>(siteId),
      'siteName': serializer.toJson<String?>(siteName),
      'status': serializer.toJson<String>(status),
      'answers': serializer.toJson<String>(answers),
      'evidence': serializer.toJson<String>(evidence),
      'scorePercent': serializer.toJson<double?>(scorePercent),
      'gradeLabel': serializer.toJson<String?>(gradeLabel),
      'gradeColor': serializer.toJson<String?>(gradeColor),
      'autoFailed': serializer.toJson<bool>(autoFailed),
      'createdBy': serializer.toJson<String>(createdBy),
      'createdByName': serializer.toJson<String>(createdByName),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'submittedAt': serializer.toJson<DateTime?>(submittedAt),
      'dirty': serializer.toJson<bool>(dirty),
      'serverUpdatedAt': serializer.toJson<String?>(serverUpdatedAt),
      'syncError': serializer.toJson<String?>(syncError),
    };
  }

  AuditRow copyWith({
    String? id,
    String? orgId,
    String? formId,
    String? formVersionId,
    String? formTitle,
    String? definition,
    Value<String?> siteId = const Value.absent(),
    Value<String?> siteName = const Value.absent(),
    String? status,
    String? answers,
    String? evidence,
    Value<double?> scorePercent = const Value.absent(),
    Value<String?> gradeLabel = const Value.absent(),
    Value<String?> gradeColor = const Value.absent(),
    bool? autoFailed,
    String? createdBy,
    String? createdByName,
    DateTime? startedAt,
    DateTime? updatedAt,
    Value<DateTime?> submittedAt = const Value.absent(),
    bool? dirty,
    Value<String?> serverUpdatedAt = const Value.absent(),
    Value<String?> syncError = const Value.absent(),
  }) => AuditRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    formId: formId ?? this.formId,
    formVersionId: formVersionId ?? this.formVersionId,
    formTitle: formTitle ?? this.formTitle,
    definition: definition ?? this.definition,
    siteId: siteId.present ? siteId.value : this.siteId,
    siteName: siteName.present ? siteName.value : this.siteName,
    status: status ?? this.status,
    answers: answers ?? this.answers,
    evidence: evidence ?? this.evidence,
    scorePercent: scorePercent.present ? scorePercent.value : this.scorePercent,
    gradeLabel: gradeLabel.present ? gradeLabel.value : this.gradeLabel,
    gradeColor: gradeColor.present ? gradeColor.value : this.gradeColor,
    autoFailed: autoFailed ?? this.autoFailed,
    createdBy: createdBy ?? this.createdBy,
    createdByName: createdByName ?? this.createdByName,
    startedAt: startedAt ?? this.startedAt,
    updatedAt: updatedAt ?? this.updatedAt,
    submittedAt: submittedAt.present ? submittedAt.value : this.submittedAt,
    dirty: dirty ?? this.dirty,
    serverUpdatedAt: serverUpdatedAt.present ? serverUpdatedAt.value : this.serverUpdatedAt,
    syncError: syncError.present ? syncError.value : this.syncError,
  );
  AuditRow copyWithCompanion(AuditsCompanion data) {
    return AuditRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      formId: data.formId.present ? data.formId.value : this.formId,
      formVersionId: data.formVersionId.present ? data.formVersionId.value : this.formVersionId,
      formTitle: data.formTitle.present ? data.formTitle.value : this.formTitle,
      definition: data.definition.present ? data.definition.value : this.definition,
      siteId: data.siteId.present ? data.siteId.value : this.siteId,
      siteName: data.siteName.present ? data.siteName.value : this.siteName,
      status: data.status.present ? data.status.value : this.status,
      answers: data.answers.present ? data.answers.value : this.answers,
      evidence: data.evidence.present ? data.evidence.value : this.evidence,
      scorePercent: data.scorePercent.present ? data.scorePercent.value : this.scorePercent,
      gradeLabel: data.gradeLabel.present ? data.gradeLabel.value : this.gradeLabel,
      gradeColor: data.gradeColor.present ? data.gradeColor.value : this.gradeColor,
      autoFailed: data.autoFailed.present ? data.autoFailed.value : this.autoFailed,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      createdByName: data.createdByName.present ? data.createdByName.value : this.createdByName,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      submittedAt: data.submittedAt.present ? data.submittedAt.value : this.submittedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
      syncError: data.syncError.present ? data.syncError.value : this.syncError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AuditRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('formId: $formId, ')
          ..write('formVersionId: $formVersionId, ')
          ..write('formTitle: $formTitle, ')
          ..write('definition: $definition, ')
          ..write('siteId: $siteId, ')
          ..write('siteName: $siteName, ')
          ..write('status: $status, ')
          ..write('answers: $answers, ')
          ..write('evidence: $evidence, ')
          ..write('scorePercent: $scorePercent, ')
          ..write('gradeLabel: $gradeLabel, ')
          ..write('gradeColor: $gradeColor, ')
          ..write('autoFailed: $autoFailed, ')
          ..write('createdBy: $createdBy, ')
          ..write('createdByName: $createdByName, ')
          ..write('startedAt: $startedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('submittedAt: $submittedAt, ')
          ..write('dirty: $dirty, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('syncError: $syncError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    orgId,
    formId,
    formVersionId,
    formTitle,
    definition,
    siteId,
    siteName,
    status,
    answers,
    evidence,
    scorePercent,
    gradeLabel,
    gradeColor,
    autoFailed,
    createdBy,
    createdByName,
    startedAt,
    updatedAt,
    submittedAt,
    dirty,
    serverUpdatedAt,
    syncError,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AuditRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.formId == this.formId &&
          other.formVersionId == this.formVersionId &&
          other.formTitle == this.formTitle &&
          other.definition == this.definition &&
          other.siteId == this.siteId &&
          other.siteName == this.siteName &&
          other.status == this.status &&
          other.answers == this.answers &&
          other.evidence == this.evidence &&
          other.scorePercent == this.scorePercent &&
          other.gradeLabel == this.gradeLabel &&
          other.gradeColor == this.gradeColor &&
          other.autoFailed == this.autoFailed &&
          other.createdBy == this.createdBy &&
          other.createdByName == this.createdByName &&
          other.startedAt == this.startedAt &&
          other.updatedAt == this.updatedAt &&
          other.submittedAt == this.submittedAt &&
          other.dirty == this.dirty &&
          other.serverUpdatedAt == this.serverUpdatedAt &&
          other.syncError == this.syncError);
}

class AuditsCompanion extends UpdateCompanion<AuditRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> formId;
  final Value<String> formVersionId;
  final Value<String> formTitle;
  final Value<String> definition;
  final Value<String?> siteId;
  final Value<String?> siteName;
  final Value<String> status;
  final Value<String> answers;
  final Value<String> evidence;
  final Value<double?> scorePercent;
  final Value<String?> gradeLabel;
  final Value<String?> gradeColor;
  final Value<bool> autoFailed;
  final Value<String> createdBy;
  final Value<String> createdByName;
  final Value<DateTime> startedAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> submittedAt;
  final Value<bool> dirty;
  final Value<String?> serverUpdatedAt;
  final Value<String?> syncError;
  final Value<int> rowid;
  const AuditsCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.formId = const Value.absent(),
    this.formVersionId = const Value.absent(),
    this.formTitle = const Value.absent(),
    this.definition = const Value.absent(),
    this.siteId = const Value.absent(),
    this.siteName = const Value.absent(),
    this.status = const Value.absent(),
    this.answers = const Value.absent(),
    this.evidence = const Value.absent(),
    this.scorePercent = const Value.absent(),
    this.gradeLabel = const Value.absent(),
    this.gradeColor = const Value.absent(),
    this.autoFailed = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.createdByName = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.submittedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.syncError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AuditsCompanion.insert({
    required String id,
    required String orgId,
    required String formId,
    required String formVersionId,
    required String formTitle,
    required String definition,
    this.siteId = const Value.absent(),
    this.siteName = const Value.absent(),
    required String status,
    this.answers = const Value.absent(),
    this.evidence = const Value.absent(),
    this.scorePercent = const Value.absent(),
    this.gradeLabel = const Value.absent(),
    this.gradeColor = const Value.absent(),
    this.autoFailed = const Value.absent(),
    required String createdBy,
    required String createdByName,
    required DateTime startedAt,
    required DateTime updatedAt,
    this.submittedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.syncError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       formId = Value(formId),
       formVersionId = Value(formVersionId),
       formTitle = Value(formTitle),
       definition = Value(definition),
       status = Value(status),
       createdBy = Value(createdBy),
       createdByName = Value(createdByName),
       startedAt = Value(startedAt),
       updatedAt = Value(updatedAt);
  static Insertable<AuditRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? formId,
    Expression<String>? formVersionId,
    Expression<String>? formTitle,
    Expression<String>? definition,
    Expression<String>? siteId,
    Expression<String>? siteName,
    Expression<String>? status,
    Expression<String>? answers,
    Expression<String>? evidence,
    Expression<double>? scorePercent,
    Expression<String>? gradeLabel,
    Expression<String>? gradeColor,
    Expression<bool>? autoFailed,
    Expression<String>? createdBy,
    Expression<String>? createdByName,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? submittedAt,
    Expression<bool>? dirty,
    Expression<String>? serverUpdatedAt,
    Expression<String>? syncError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (formId != null) 'form_id': formId,
      if (formVersionId != null) 'form_version_id': formVersionId,
      if (formTitle != null) 'form_title': formTitle,
      if (definition != null) 'definition': definition,
      if (siteId != null) 'site_id': siteId,
      if (siteName != null) 'site_name': siteName,
      if (status != null) 'status': status,
      if (answers != null) 'answers': answers,
      if (evidence != null) 'evidence': evidence,
      if (scorePercent != null) 'score_percent': scorePercent,
      if (gradeLabel != null) 'grade_label': gradeLabel,
      if (gradeColor != null) 'grade_color': gradeColor,
      if (autoFailed != null) 'auto_failed': autoFailed,
      if (createdBy != null) 'created_by': createdBy,
      if (createdByName != null) 'created_by_name': createdByName,
      if (startedAt != null) 'started_at': startedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (submittedAt != null) 'submitted_at': submittedAt,
      if (dirty != null) 'dirty': dirty,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (syncError != null) 'sync_error': syncError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AuditsCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? formId,
    Value<String>? formVersionId,
    Value<String>? formTitle,
    Value<String>? definition,
    Value<String?>? siteId,
    Value<String?>? siteName,
    Value<String>? status,
    Value<String>? answers,
    Value<String>? evidence,
    Value<double?>? scorePercent,
    Value<String?>? gradeLabel,
    Value<String?>? gradeColor,
    Value<bool>? autoFailed,
    Value<String>? createdBy,
    Value<String>? createdByName,
    Value<DateTime>? startedAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? submittedAt,
    Value<bool>? dirty,
    Value<String?>? serverUpdatedAt,
    Value<String?>? syncError,
    Value<int>? rowid,
  }) {
    return AuditsCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      formId: formId ?? this.formId,
      formVersionId: formVersionId ?? this.formVersionId,
      formTitle: formTitle ?? this.formTitle,
      definition: definition ?? this.definition,
      siteId: siteId ?? this.siteId,
      siteName: siteName ?? this.siteName,
      status: status ?? this.status,
      answers: answers ?? this.answers,
      evidence: evidence ?? this.evidence,
      scorePercent: scorePercent ?? this.scorePercent,
      gradeLabel: gradeLabel ?? this.gradeLabel,
      gradeColor: gradeColor ?? this.gradeColor,
      autoFailed: autoFailed ?? this.autoFailed,
      createdBy: createdBy ?? this.createdBy,
      createdByName: createdByName ?? this.createdByName,
      startedAt: startedAt ?? this.startedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      submittedAt: submittedAt ?? this.submittedAt,
      dirty: dirty ?? this.dirty,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      syncError: syncError ?? this.syncError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (formId.present) {
      map['form_id'] = Variable<String>(formId.value);
    }
    if (formVersionId.present) {
      map['form_version_id'] = Variable<String>(formVersionId.value);
    }
    if (formTitle.present) {
      map['form_title'] = Variable<String>(formTitle.value);
    }
    if (definition.present) {
      map['definition'] = Variable<String>(definition.value);
    }
    if (siteId.present) {
      map['site_id'] = Variable<String>(siteId.value);
    }
    if (siteName.present) {
      map['site_name'] = Variable<String>(siteName.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (answers.present) {
      map['answers'] = Variable<String>(answers.value);
    }
    if (evidence.present) {
      map['evidence'] = Variable<String>(evidence.value);
    }
    if (scorePercent.present) {
      map['score_percent'] = Variable<double>(scorePercent.value);
    }
    if (gradeLabel.present) {
      map['grade_label'] = Variable<String>(gradeLabel.value);
    }
    if (gradeColor.present) {
      map['grade_color'] = Variable<String>(gradeColor.value);
    }
    if (autoFailed.present) {
      map['auto_failed'] = Variable<bool>(autoFailed.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (createdByName.present) {
      map['created_by_name'] = Variable<String>(createdByName.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (submittedAt.present) {
      map['submitted_at'] = Variable<DateTime>(submittedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<String>(serverUpdatedAt.value);
    }
    if (syncError.present) {
      map['sync_error'] = Variable<String>(syncError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AuditsCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('formId: $formId, ')
          ..write('formVersionId: $formVersionId, ')
          ..write('formTitle: $formTitle, ')
          ..write('definition: $definition, ')
          ..write('siteId: $siteId, ')
          ..write('siteName: $siteName, ')
          ..write('status: $status, ')
          ..write('answers: $answers, ')
          ..write('evidence: $evidence, ')
          ..write('scorePercent: $scorePercent, ')
          ..write('gradeLabel: $gradeLabel, ')
          ..write('gradeColor: $gradeColor, ')
          ..write('autoFailed: $autoFailed, ')
          ..write('createdBy: $createdBy, ')
          ..write('createdByName: $createdByName, ')
          ..write('startedAt: $startedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('submittedAt: $submittedAt, ')
          ..write('dirty: $dirty, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('syncError: $syncError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AttachmentsTable extends Attachments with TableInfo<$AttachmentsTable, AttachmentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AttachmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _auditIdMeta = const VerificationMeta('auditId');
  @override
  late final GeneratedColumn<String> auditId = GeneratedColumn<String>(
    'audit_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fieldIdMeta = const VerificationMeta('fieldId');
  @override
  late final GeneratedColumn<String> fieldId = GeneratedColumn<String>(
    'field_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeMeta = const VerificationMeta('mime');
  @override
  late final GeneratedColumn<String> mime = GeneratedColumn<String>(
    'mime',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<Uint8List> bytes = GeneratedColumn<Uint8List>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeMeta = const VerificationMeta('size');
  @override
  late final GeneratedColumn<int> size = GeneratedColumn<int>(
    'size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionIdMeta = const VerificationMeta('actionId');
  @override
  late final GeneratedColumn<String> actionId = GeneratedColumn<String>(
    'action_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uploadedMeta = const VerificationMeta('uploaded');
  @override
  late final GeneratedColumn<bool> uploaded = GeneratedColumn<bool>(
    'uploaded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("uploaded" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    auditId,
    fieldId,
    kind,
    mime,
    bytes,
    size,
    createdAt,
    actionId,
    uploaded,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'attachments';
  @override
  VerificationContext validateIntegrity(
    Insertable<AttachmentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(_orgIdMeta, orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta));
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('audit_id')) {
      context.handle(_auditIdMeta, auditId.isAcceptableOrUnknown(data['audit_id']!, _auditIdMeta));
    } else if (isInserting) {
      context.missing(_auditIdMeta);
    }
    if (data.containsKey('field_id')) {
      context.handle(_fieldIdMeta, fieldId.isAcceptableOrUnknown(data['field_id']!, _fieldIdMeta));
    } else if (isInserting) {
      context.missing(_fieldIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('mime')) {
      context.handle(_mimeMeta, mime.isAcceptableOrUnknown(data['mime']!, _mimeMeta));
    } else if (isInserting) {
      context.missing(_mimeMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(_bytesMeta, bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta));
    } else if (isInserting) {
      context.missing(_bytesMeta);
    }
    if (data.containsKey('size')) {
      context.handle(_sizeMeta, size.isAcceptableOrUnknown(data['size']!, _sizeMeta));
    } else if (isInserting) {
      context.missing(_sizeMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('action_id')) {
      context.handle(
        _actionIdMeta,
        actionId.isAcceptableOrUnknown(data['action_id']!, _actionIdMeta),
      );
    }
    if (data.containsKey('uploaded')) {
      context.handle(
        _uploadedMeta,
        uploaded.isAcceptableOrUnknown(data['uploaded']!, _uploadedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AttachmentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AttachmentRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      auditId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audit_id'],
      )!,
      fieldId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      mime: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}mime'])!,
      bytes: attachedDatabase.typeMapping.read(DriftSqlType.blob, data['${effectivePrefix}bytes'])!,
      size: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}size'])!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      actionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_id'],
      ),
      uploaded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}uploaded'],
      )!,
    );
  }

  @override
  $AttachmentsTable createAlias(String alias) {
    return $AttachmentsTable(attachedDatabase, alias);
  }
}

class AttachmentRow extends DataClass implements Insertable<AttachmentRow> {
  /// UUID made on the phone; the server keeps the same id.
  final String id;
  final String orgId;
  final String auditId;
  final String fieldId;

  /// 'photo', 'signature' or 'action_proof'.
  final String kind;
  final String mime;
  final Uint8List bytes;
  final int size;
  final DateTime createdAt;

  /// Set when it belongs to a corrective action (proof photo).
  final String? actionId;
  final bool uploaded;
  const AttachmentRow({
    required this.id,
    required this.orgId,
    required this.auditId,
    required this.fieldId,
    required this.kind,
    required this.mime,
    required this.bytes,
    required this.size,
    required this.createdAt,
    this.actionId,
    required this.uploaded,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['audit_id'] = Variable<String>(auditId);
    map['field_id'] = Variable<String>(fieldId);
    map['kind'] = Variable<String>(kind);
    map['mime'] = Variable<String>(mime);
    map['bytes'] = Variable<Uint8List>(bytes);
    map['size'] = Variable<int>(size);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || actionId != null) {
      map['action_id'] = Variable<String>(actionId);
    }
    map['uploaded'] = Variable<bool>(uploaded);
    return map;
  }

  AttachmentsCompanion toCompanion(bool nullToAbsent) {
    return AttachmentsCompanion(
      id: Value(id),
      orgId: Value(orgId),
      auditId: Value(auditId),
      fieldId: Value(fieldId),
      kind: Value(kind),
      mime: Value(mime),
      bytes: Value(bytes),
      size: Value(size),
      createdAt: Value(createdAt),
      actionId: actionId == null && nullToAbsent ? const Value.absent() : Value(actionId),
      uploaded: Value(uploaded),
    );
  }

  factory AttachmentRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AttachmentRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      auditId: serializer.fromJson<String>(json['auditId']),
      fieldId: serializer.fromJson<String>(json['fieldId']),
      kind: serializer.fromJson<String>(json['kind']),
      mime: serializer.fromJson<String>(json['mime']),
      bytes: serializer.fromJson<Uint8List>(json['bytes']),
      size: serializer.fromJson<int>(json['size']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      actionId: serializer.fromJson<String?>(json['actionId']),
      uploaded: serializer.fromJson<bool>(json['uploaded']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'auditId': serializer.toJson<String>(auditId),
      'fieldId': serializer.toJson<String>(fieldId),
      'kind': serializer.toJson<String>(kind),
      'mime': serializer.toJson<String>(mime),
      'bytes': serializer.toJson<Uint8List>(bytes),
      'size': serializer.toJson<int>(size),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'actionId': serializer.toJson<String?>(actionId),
      'uploaded': serializer.toJson<bool>(uploaded),
    };
  }

  AttachmentRow copyWith({
    String? id,
    String? orgId,
    String? auditId,
    String? fieldId,
    String? kind,
    String? mime,
    Uint8List? bytes,
    int? size,
    DateTime? createdAt,
    Value<String?> actionId = const Value.absent(),
    bool? uploaded,
  }) => AttachmentRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    auditId: auditId ?? this.auditId,
    fieldId: fieldId ?? this.fieldId,
    kind: kind ?? this.kind,
    mime: mime ?? this.mime,
    bytes: bytes ?? this.bytes,
    size: size ?? this.size,
    createdAt: createdAt ?? this.createdAt,
    actionId: actionId.present ? actionId.value : this.actionId,
    uploaded: uploaded ?? this.uploaded,
  );
  AttachmentRow copyWithCompanion(AttachmentsCompanion data) {
    return AttachmentRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      auditId: data.auditId.present ? data.auditId.value : this.auditId,
      fieldId: data.fieldId.present ? data.fieldId.value : this.fieldId,
      kind: data.kind.present ? data.kind.value : this.kind,
      mime: data.mime.present ? data.mime.value : this.mime,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      size: data.size.present ? data.size.value : this.size,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      actionId: data.actionId.present ? data.actionId.value : this.actionId,
      uploaded: data.uploaded.present ? data.uploaded.value : this.uploaded,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AttachmentRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('auditId: $auditId, ')
          ..write('fieldId: $fieldId, ')
          ..write('kind: $kind, ')
          ..write('mime: $mime, ')
          ..write('bytes: $bytes, ')
          ..write('size: $size, ')
          ..write('createdAt: $createdAt, ')
          ..write('actionId: $actionId, ')
          ..write('uploaded: $uploaded')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    auditId,
    fieldId,
    kind,
    mime,
    $driftBlobEquality.hash(bytes),
    size,
    createdAt,
    actionId,
    uploaded,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AttachmentRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.auditId == this.auditId &&
          other.fieldId == this.fieldId &&
          other.kind == this.kind &&
          other.mime == this.mime &&
          $driftBlobEquality.equals(other.bytes, this.bytes) &&
          other.size == this.size &&
          other.createdAt == this.createdAt &&
          other.actionId == this.actionId &&
          other.uploaded == this.uploaded);
}

class AttachmentsCompanion extends UpdateCompanion<AttachmentRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> auditId;
  final Value<String> fieldId;
  final Value<String> kind;
  final Value<String> mime;
  final Value<Uint8List> bytes;
  final Value<int> size;
  final Value<DateTime> createdAt;
  final Value<String?> actionId;
  final Value<bool> uploaded;
  final Value<int> rowid;
  const AttachmentsCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.auditId = const Value.absent(),
    this.fieldId = const Value.absent(),
    this.kind = const Value.absent(),
    this.mime = const Value.absent(),
    this.bytes = const Value.absent(),
    this.size = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.actionId = const Value.absent(),
    this.uploaded = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AttachmentsCompanion.insert({
    required String id,
    required String orgId,
    required String auditId,
    required String fieldId,
    required String kind,
    required String mime,
    required Uint8List bytes,
    required int size,
    required DateTime createdAt,
    this.actionId = const Value.absent(),
    this.uploaded = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       auditId = Value(auditId),
       fieldId = Value(fieldId),
       kind = Value(kind),
       mime = Value(mime),
       bytes = Value(bytes),
       size = Value(size),
       createdAt = Value(createdAt);
  static Insertable<AttachmentRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? auditId,
    Expression<String>? fieldId,
    Expression<String>? kind,
    Expression<String>? mime,
    Expression<Uint8List>? bytes,
    Expression<int>? size,
    Expression<DateTime>? createdAt,
    Expression<String>? actionId,
    Expression<bool>? uploaded,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (auditId != null) 'audit_id': auditId,
      if (fieldId != null) 'field_id': fieldId,
      if (kind != null) 'kind': kind,
      if (mime != null) 'mime': mime,
      if (bytes != null) 'bytes': bytes,
      if (size != null) 'size': size,
      if (createdAt != null) 'created_at': createdAt,
      if (actionId != null) 'action_id': actionId,
      if (uploaded != null) 'uploaded': uploaded,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AttachmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? auditId,
    Value<String>? fieldId,
    Value<String>? kind,
    Value<String>? mime,
    Value<Uint8List>? bytes,
    Value<int>? size,
    Value<DateTime>? createdAt,
    Value<String?>? actionId,
    Value<bool>? uploaded,
    Value<int>? rowid,
  }) {
    return AttachmentsCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      auditId: auditId ?? this.auditId,
      fieldId: fieldId ?? this.fieldId,
      kind: kind ?? this.kind,
      mime: mime ?? this.mime,
      bytes: bytes ?? this.bytes,
      size: size ?? this.size,
      createdAt: createdAt ?? this.createdAt,
      actionId: actionId ?? this.actionId,
      uploaded: uploaded ?? this.uploaded,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (auditId.present) {
      map['audit_id'] = Variable<String>(auditId.value);
    }
    if (fieldId.present) {
      map['field_id'] = Variable<String>(fieldId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (mime.present) {
      map['mime'] = Variable<String>(mime.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<Uint8List>(bytes.value);
    }
    if (size.present) {
      map['size'] = Variable<int>(size.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (actionId.present) {
      map['action_id'] = Variable<String>(actionId.value);
    }
    if (uploaded.present) {
      map['uploaded'] = Variable<bool>(uploaded.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AttachmentsCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('auditId: $auditId, ')
          ..write('fieldId: $fieldId, ')
          ..write('kind: $kind, ')
          ..write('mime: $mime, ')
          ..write('bytes: $bytes, ')
          ..write('size: $size, ')
          ..write('createdAt: $createdAt, ')
          ..write('actionId: $actionId, ')
          ..write('uploaded: $uploaded, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CorrectiveActionsTable extends CorrectiveActions
    with TableInfo<$CorrectiveActionsTable, ActionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CorrectiveActionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _auditIdMeta = const VerificationMeta('auditId');
  @override
  late final GeneratedColumn<String> auditId = GeneratedColumn<String>(
    'audit_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fieldIdMeta = const VerificationMeta('fieldId');
  @override
  late final GeneratedColumn<String> fieldId = GeneratedColumn<String>(
    'field_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _auditTitleMeta = const VerificationMeta('auditTitle');
  @override
  late final GeneratedColumn<String> auditTitle = GeneratedColumn<String>(
    'audit_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _siteNameMeta = const VerificationMeta('siteName');
  @override
  late final GeneratedColumn<String> siteName = GeneratedColumn<String>(
    'site_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _descriptionMeta = const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _priorityMeta = const VerificationMeta('priority');
  @override
  late final GeneratedColumn<String> priority = GeneratedColumn<String>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('medium'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('open'),
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta('ownerId');
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ownerNameMeta = const VerificationMeta('ownerName');
  @override
  late final GeneratedColumn<String> ownerName = GeneratedColumn<String>(
    'owner_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta('dueDate');
  @override
  late final GeneratedColumn<String> dueDate = GeneratedColumn<String>(
    'due_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _proofNoteMeta = const VerificationMeta('proofNote');
  @override
  late final GeneratedColumn<String> proofNote = GeneratedColumn<String>(
    'proof_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sendBackReasonMeta = const VerificationMeta('sendBackReason');
  @override
  late final GeneratedColumn<String> sendBackReason = GeneratedColumn<String>(
    'send_back_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta('createdBy');
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByNameMeta = const VerificationMeta('createdByName');
  @override
  late final GeneratedColumn<String> createdByName = GeneratedColumn<String>(
    'created_by_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pendingTransitionMeta = const VerificationMeta(
    'pendingTransition',
  );
  @override
  late final GeneratedColumn<String> pendingTransition = GeneratedColumn<String>(
    'pending_transition',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pendingNoteMeta = const VerificationMeta('pendingNote');
  @override
  late final GeneratedColumn<String> pendingNote = GeneratedColumn<String>(
    'pending_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("dirty" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta('serverUpdatedAt');
  @override
  late final GeneratedColumn<String> serverUpdatedAt = GeneratedColumn<String>(
    'server_updated_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncErrorMeta = const VerificationMeta('syncError');
  @override
  late final GeneratedColumn<String> syncError = GeneratedColumn<String>(
    'sync_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    auditId,
    fieldId,
    auditTitle,
    siteName,
    title,
    description,
    priority,
    status,
    ownerId,
    ownerName,
    dueDate,
    proofNote,
    sendBackReason,
    createdBy,
    createdByName,
    updatedAt,
    pendingTransition,
    pendingNote,
    dirty,
    serverUpdatedAt,
    syncError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'corrective_actions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ActionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(_orgIdMeta, orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta));
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('audit_id')) {
      context.handle(_auditIdMeta, auditId.isAcceptableOrUnknown(data['audit_id']!, _auditIdMeta));
    } else if (isInserting) {
      context.missing(_auditIdMeta);
    }
    if (data.containsKey('field_id')) {
      context.handle(_fieldIdMeta, fieldId.isAcceptableOrUnknown(data['field_id']!, _fieldIdMeta));
    }
    if (data.containsKey('audit_title')) {
      context.handle(
        _auditTitleMeta,
        auditTitle.isAcceptableOrUnknown(data['audit_title']!, _auditTitleMeta),
      );
    }
    if (data.containsKey('site_name')) {
      context.handle(
        _siteNameMeta,
        siteName.isAcceptableOrUnknown(data['site_name']!, _siteNameMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(data['description']!, _descriptionMeta),
      );
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('owner_id')) {
      context.handle(_ownerIdMeta, ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta));
    }
    if (data.containsKey('owner_name')) {
      context.handle(
        _ownerNameMeta,
        ownerName.isAcceptableOrUnknown(data['owner_name']!, _ownerNameMeta),
      );
    }
    if (data.containsKey('due_date')) {
      context.handle(_dueDateMeta, dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta));
    }
    if (data.containsKey('proof_note')) {
      context.handle(
        _proofNoteMeta,
        proofNote.isAcceptableOrUnknown(data['proof_note']!, _proofNoteMeta),
      );
    }
    if (data.containsKey('send_back_reason')) {
      context.handle(
        _sendBackReasonMeta,
        sendBackReason.isAcceptableOrUnknown(data['send_back_reason']!, _sendBackReasonMeta),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('created_by_name')) {
      context.handle(
        _createdByNameMeta,
        createdByName.isAcceptableOrUnknown(data['created_by_name']!, _createdByNameMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByNameMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('pending_transition')) {
      context.handle(
        _pendingTransitionMeta,
        pendingTransition.isAcceptableOrUnknown(
          data['pending_transition']!,
          _pendingTransitionMeta,
        ),
      );
    }
    if (data.containsKey('pending_note')) {
      context.handle(
        _pendingNoteMeta,
        pendingNote.isAcceptableOrUnknown(data['pending_note']!, _pendingNoteMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(_dirtyMeta, dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta));
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(data['server_updated_at']!, _serverUpdatedAtMeta),
      );
    }
    if (data.containsKey('sync_error')) {
      context.handle(
        _syncErrorMeta,
        syncError.isAcceptableOrUnknown(data['sync_error']!, _syncErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ActionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActionRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      auditId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audit_id'],
      )!,
      fieldId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field_id'],
      ),
      auditTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audit_title'],
      ),
      siteName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}site_name'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}priority'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      ),
      ownerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_name'],
      ),
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}due_date'],
      ),
      proofNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}proof_note'],
      ),
      sendBackReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}send_back_reason'],
      ),
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      createdByName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by_name'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      pendingTransition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pending_transition'],
      ),
      pendingNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pending_note'],
      ),
      dirty: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}dirty'])!,
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_updated_at'],
      ),
      syncError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_error'],
      ),
    );
  }

  @override
  $CorrectiveActionsTable createAlias(String alias) {
    return $CorrectiveActionsTable(attachedDatabase, alias);
  }
}

class ActionRow extends DataClass implements Insertable<ActionRow> {
  final String id;
  final String orgId;
  final String auditId;
  final String? fieldId;
  final String? auditTitle;
  final String? siteName;
  final String title;
  final String? description;

  /// low | medium | high | critical
  final String priority;

  /// open | in_progress | submitted | done
  final String status;
  final String? ownerId;
  final String? ownerName;

  /// 'yyyy-mm-dd'
  final String? dueDate;
  final String? proofNote;
  final String? sendBackReason;
  final String createdBy;
  final String createdByName;
  final DateTime updatedAt;

  /// A status change made on the phone, waiting to be sent (+ its note).
  final String? pendingTransition;
  final String? pendingNote;
  final bool dirty;
  final String? serverUpdatedAt;
  final String? syncError;
  const ActionRow({
    required this.id,
    required this.orgId,
    required this.auditId,
    this.fieldId,
    this.auditTitle,
    this.siteName,
    required this.title,
    this.description,
    required this.priority,
    required this.status,
    this.ownerId,
    this.ownerName,
    this.dueDate,
    this.proofNote,
    this.sendBackReason,
    required this.createdBy,
    required this.createdByName,
    required this.updatedAt,
    this.pendingTransition,
    this.pendingNote,
    required this.dirty,
    this.serverUpdatedAt,
    this.syncError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['audit_id'] = Variable<String>(auditId);
    if (!nullToAbsent || fieldId != null) {
      map['field_id'] = Variable<String>(fieldId);
    }
    if (!nullToAbsent || auditTitle != null) {
      map['audit_title'] = Variable<String>(auditTitle);
    }
    if (!nullToAbsent || siteName != null) {
      map['site_name'] = Variable<String>(siteName);
    }
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['priority'] = Variable<String>(priority);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || ownerId != null) {
      map['owner_id'] = Variable<String>(ownerId);
    }
    if (!nullToAbsent || ownerName != null) {
      map['owner_name'] = Variable<String>(ownerName);
    }
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] = Variable<String>(dueDate);
    }
    if (!nullToAbsent || proofNote != null) {
      map['proof_note'] = Variable<String>(proofNote);
    }
    if (!nullToAbsent || sendBackReason != null) {
      map['send_back_reason'] = Variable<String>(sendBackReason);
    }
    map['created_by'] = Variable<String>(createdBy);
    map['created_by_name'] = Variable<String>(createdByName);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || pendingTransition != null) {
      map['pending_transition'] = Variable<String>(pendingTransition);
    }
    if (!nullToAbsent || pendingNote != null) {
      map['pending_note'] = Variable<String>(pendingNote);
    }
    map['dirty'] = Variable<bool>(dirty);
    if (!nullToAbsent || serverUpdatedAt != null) {
      map['server_updated_at'] = Variable<String>(serverUpdatedAt);
    }
    if (!nullToAbsent || syncError != null) {
      map['sync_error'] = Variable<String>(syncError);
    }
    return map;
  }

  CorrectiveActionsCompanion toCompanion(bool nullToAbsent) {
    return CorrectiveActionsCompanion(
      id: Value(id),
      orgId: Value(orgId),
      auditId: Value(auditId),
      fieldId: fieldId == null && nullToAbsent ? const Value.absent() : Value(fieldId),
      auditTitle: auditTitle == null && nullToAbsent ? const Value.absent() : Value(auditTitle),
      siteName: siteName == null && nullToAbsent ? const Value.absent() : Value(siteName),
      title: Value(title),
      description: description == null && nullToAbsent ? const Value.absent() : Value(description),
      priority: Value(priority),
      status: Value(status),
      ownerId: ownerId == null && nullToAbsent ? const Value.absent() : Value(ownerId),
      ownerName: ownerName == null && nullToAbsent ? const Value.absent() : Value(ownerName),
      dueDate: dueDate == null && nullToAbsent ? const Value.absent() : Value(dueDate),
      proofNote: proofNote == null && nullToAbsent ? const Value.absent() : Value(proofNote),
      sendBackReason: sendBackReason == null && nullToAbsent
          ? const Value.absent()
          : Value(sendBackReason),
      createdBy: Value(createdBy),
      createdByName: Value(createdByName),
      updatedAt: Value(updatedAt),
      pendingTransition: pendingTransition == null && nullToAbsent
          ? const Value.absent()
          : Value(pendingTransition),
      pendingNote: pendingNote == null && nullToAbsent ? const Value.absent() : Value(pendingNote),
      dirty: Value(dirty),
      serverUpdatedAt: serverUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(serverUpdatedAt),
      syncError: syncError == null && nullToAbsent ? const Value.absent() : Value(syncError),
    );
  }

  factory ActionRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActionRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      auditId: serializer.fromJson<String>(json['auditId']),
      fieldId: serializer.fromJson<String?>(json['fieldId']),
      auditTitle: serializer.fromJson<String?>(json['auditTitle']),
      siteName: serializer.fromJson<String?>(json['siteName']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      priority: serializer.fromJson<String>(json['priority']),
      status: serializer.fromJson<String>(json['status']),
      ownerId: serializer.fromJson<String?>(json['ownerId']),
      ownerName: serializer.fromJson<String?>(json['ownerName']),
      dueDate: serializer.fromJson<String?>(json['dueDate']),
      proofNote: serializer.fromJson<String?>(json['proofNote']),
      sendBackReason: serializer.fromJson<String?>(json['sendBackReason']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      createdByName: serializer.fromJson<String>(json['createdByName']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      pendingTransition: serializer.fromJson<String?>(json['pendingTransition']),
      pendingNote: serializer.fromJson<String?>(json['pendingNote']),
      dirty: serializer.fromJson<bool>(json['dirty']),
      serverUpdatedAt: serializer.fromJson<String?>(json['serverUpdatedAt']),
      syncError: serializer.fromJson<String?>(json['syncError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'auditId': serializer.toJson<String>(auditId),
      'fieldId': serializer.toJson<String?>(fieldId),
      'auditTitle': serializer.toJson<String?>(auditTitle),
      'siteName': serializer.toJson<String?>(siteName),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'priority': serializer.toJson<String>(priority),
      'status': serializer.toJson<String>(status),
      'ownerId': serializer.toJson<String?>(ownerId),
      'ownerName': serializer.toJson<String?>(ownerName),
      'dueDate': serializer.toJson<String?>(dueDate),
      'proofNote': serializer.toJson<String?>(proofNote),
      'sendBackReason': serializer.toJson<String?>(sendBackReason),
      'createdBy': serializer.toJson<String>(createdBy),
      'createdByName': serializer.toJson<String>(createdByName),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'pendingTransition': serializer.toJson<String?>(pendingTransition),
      'pendingNote': serializer.toJson<String?>(pendingNote),
      'dirty': serializer.toJson<bool>(dirty),
      'serverUpdatedAt': serializer.toJson<String?>(serverUpdatedAt),
      'syncError': serializer.toJson<String?>(syncError),
    };
  }

  ActionRow copyWith({
    String? id,
    String? orgId,
    String? auditId,
    Value<String?> fieldId = const Value.absent(),
    Value<String?> auditTitle = const Value.absent(),
    Value<String?> siteName = const Value.absent(),
    String? title,
    Value<String?> description = const Value.absent(),
    String? priority,
    String? status,
    Value<String?> ownerId = const Value.absent(),
    Value<String?> ownerName = const Value.absent(),
    Value<String?> dueDate = const Value.absent(),
    Value<String?> proofNote = const Value.absent(),
    Value<String?> sendBackReason = const Value.absent(),
    String? createdBy,
    String? createdByName,
    DateTime? updatedAt,
    Value<String?> pendingTransition = const Value.absent(),
    Value<String?> pendingNote = const Value.absent(),
    bool? dirty,
    Value<String?> serverUpdatedAt = const Value.absent(),
    Value<String?> syncError = const Value.absent(),
  }) => ActionRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    auditId: auditId ?? this.auditId,
    fieldId: fieldId.present ? fieldId.value : this.fieldId,
    auditTitle: auditTitle.present ? auditTitle.value : this.auditTitle,
    siteName: siteName.present ? siteName.value : this.siteName,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    priority: priority ?? this.priority,
    status: status ?? this.status,
    ownerId: ownerId.present ? ownerId.value : this.ownerId,
    ownerName: ownerName.present ? ownerName.value : this.ownerName,
    dueDate: dueDate.present ? dueDate.value : this.dueDate,
    proofNote: proofNote.present ? proofNote.value : this.proofNote,
    sendBackReason: sendBackReason.present ? sendBackReason.value : this.sendBackReason,
    createdBy: createdBy ?? this.createdBy,
    createdByName: createdByName ?? this.createdByName,
    updatedAt: updatedAt ?? this.updatedAt,
    pendingTransition: pendingTransition.present ? pendingTransition.value : this.pendingTransition,
    pendingNote: pendingNote.present ? pendingNote.value : this.pendingNote,
    dirty: dirty ?? this.dirty,
    serverUpdatedAt: serverUpdatedAt.present ? serverUpdatedAt.value : this.serverUpdatedAt,
    syncError: syncError.present ? syncError.value : this.syncError,
  );
  ActionRow copyWithCompanion(CorrectiveActionsCompanion data) {
    return ActionRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      auditId: data.auditId.present ? data.auditId.value : this.auditId,
      fieldId: data.fieldId.present ? data.fieldId.value : this.fieldId,
      auditTitle: data.auditTitle.present ? data.auditTitle.value : this.auditTitle,
      siteName: data.siteName.present ? data.siteName.value : this.siteName,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present ? data.description.value : this.description,
      priority: data.priority.present ? data.priority.value : this.priority,
      status: data.status.present ? data.status.value : this.status,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      ownerName: data.ownerName.present ? data.ownerName.value : this.ownerName,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      proofNote: data.proofNote.present ? data.proofNote.value : this.proofNote,
      sendBackReason: data.sendBackReason.present ? data.sendBackReason.value : this.sendBackReason,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      createdByName: data.createdByName.present ? data.createdByName.value : this.createdByName,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      pendingTransition: data.pendingTransition.present
          ? data.pendingTransition.value
          : this.pendingTransition,
      pendingNote: data.pendingNote.present ? data.pendingNote.value : this.pendingNote,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
      syncError: data.syncError.present ? data.syncError.value : this.syncError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActionRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('auditId: $auditId, ')
          ..write('fieldId: $fieldId, ')
          ..write('auditTitle: $auditTitle, ')
          ..write('siteName: $siteName, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('priority: $priority, ')
          ..write('status: $status, ')
          ..write('ownerId: $ownerId, ')
          ..write('ownerName: $ownerName, ')
          ..write('dueDate: $dueDate, ')
          ..write('proofNote: $proofNote, ')
          ..write('sendBackReason: $sendBackReason, ')
          ..write('createdBy: $createdBy, ')
          ..write('createdByName: $createdByName, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('pendingTransition: $pendingTransition, ')
          ..write('pendingNote: $pendingNote, ')
          ..write('dirty: $dirty, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('syncError: $syncError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    orgId,
    auditId,
    fieldId,
    auditTitle,
    siteName,
    title,
    description,
    priority,
    status,
    ownerId,
    ownerName,
    dueDate,
    proofNote,
    sendBackReason,
    createdBy,
    createdByName,
    updatedAt,
    pendingTransition,
    pendingNote,
    dirty,
    serverUpdatedAt,
    syncError,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActionRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.auditId == this.auditId &&
          other.fieldId == this.fieldId &&
          other.auditTitle == this.auditTitle &&
          other.siteName == this.siteName &&
          other.title == this.title &&
          other.description == this.description &&
          other.priority == this.priority &&
          other.status == this.status &&
          other.ownerId == this.ownerId &&
          other.ownerName == this.ownerName &&
          other.dueDate == this.dueDate &&
          other.proofNote == this.proofNote &&
          other.sendBackReason == this.sendBackReason &&
          other.createdBy == this.createdBy &&
          other.createdByName == this.createdByName &&
          other.updatedAt == this.updatedAt &&
          other.pendingTransition == this.pendingTransition &&
          other.pendingNote == this.pendingNote &&
          other.dirty == this.dirty &&
          other.serverUpdatedAt == this.serverUpdatedAt &&
          other.syncError == this.syncError);
}

class CorrectiveActionsCompanion extends UpdateCompanion<ActionRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> auditId;
  final Value<String?> fieldId;
  final Value<String?> auditTitle;
  final Value<String?> siteName;
  final Value<String> title;
  final Value<String?> description;
  final Value<String> priority;
  final Value<String> status;
  final Value<String?> ownerId;
  final Value<String?> ownerName;
  final Value<String?> dueDate;
  final Value<String?> proofNote;
  final Value<String?> sendBackReason;
  final Value<String> createdBy;
  final Value<String> createdByName;
  final Value<DateTime> updatedAt;
  final Value<String?> pendingTransition;
  final Value<String?> pendingNote;
  final Value<bool> dirty;
  final Value<String?> serverUpdatedAt;
  final Value<String?> syncError;
  final Value<int> rowid;
  const CorrectiveActionsCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.auditId = const Value.absent(),
    this.fieldId = const Value.absent(),
    this.auditTitle = const Value.absent(),
    this.siteName = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.priority = const Value.absent(),
    this.status = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.ownerName = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.proofNote = const Value.absent(),
    this.sendBackReason = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.createdByName = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.pendingTransition = const Value.absent(),
    this.pendingNote = const Value.absent(),
    this.dirty = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.syncError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CorrectiveActionsCompanion.insert({
    required String id,
    required String orgId,
    required String auditId,
    this.fieldId = const Value.absent(),
    this.auditTitle = const Value.absent(),
    this.siteName = const Value.absent(),
    required String title,
    this.description = const Value.absent(),
    this.priority = const Value.absent(),
    this.status = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.ownerName = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.proofNote = const Value.absent(),
    this.sendBackReason = const Value.absent(),
    required String createdBy,
    required String createdByName,
    required DateTime updatedAt,
    this.pendingTransition = const Value.absent(),
    this.pendingNote = const Value.absent(),
    this.dirty = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.syncError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       auditId = Value(auditId),
       title = Value(title),
       createdBy = Value(createdBy),
       createdByName = Value(createdByName),
       updatedAt = Value(updatedAt);
  static Insertable<ActionRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? auditId,
    Expression<String>? fieldId,
    Expression<String>? auditTitle,
    Expression<String>? siteName,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? priority,
    Expression<String>? status,
    Expression<String>? ownerId,
    Expression<String>? ownerName,
    Expression<String>? dueDate,
    Expression<String>? proofNote,
    Expression<String>? sendBackReason,
    Expression<String>? createdBy,
    Expression<String>? createdByName,
    Expression<DateTime>? updatedAt,
    Expression<String>? pendingTransition,
    Expression<String>? pendingNote,
    Expression<bool>? dirty,
    Expression<String>? serverUpdatedAt,
    Expression<String>? syncError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (auditId != null) 'audit_id': auditId,
      if (fieldId != null) 'field_id': fieldId,
      if (auditTitle != null) 'audit_title': auditTitle,
      if (siteName != null) 'site_name': siteName,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (priority != null) 'priority': priority,
      if (status != null) 'status': status,
      if (ownerId != null) 'owner_id': ownerId,
      if (ownerName != null) 'owner_name': ownerName,
      if (dueDate != null) 'due_date': dueDate,
      if (proofNote != null) 'proof_note': proofNote,
      if (sendBackReason != null) 'send_back_reason': sendBackReason,
      if (createdBy != null) 'created_by': createdBy,
      if (createdByName != null) 'created_by_name': createdByName,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (pendingTransition != null) 'pending_transition': pendingTransition,
      if (pendingNote != null) 'pending_note': pendingNote,
      if (dirty != null) 'dirty': dirty,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (syncError != null) 'sync_error': syncError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CorrectiveActionsCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? auditId,
    Value<String?>? fieldId,
    Value<String?>? auditTitle,
    Value<String?>? siteName,
    Value<String>? title,
    Value<String?>? description,
    Value<String>? priority,
    Value<String>? status,
    Value<String?>? ownerId,
    Value<String?>? ownerName,
    Value<String?>? dueDate,
    Value<String?>? proofNote,
    Value<String?>? sendBackReason,
    Value<String>? createdBy,
    Value<String>? createdByName,
    Value<DateTime>? updatedAt,
    Value<String?>? pendingTransition,
    Value<String?>? pendingNote,
    Value<bool>? dirty,
    Value<String?>? serverUpdatedAt,
    Value<String?>? syncError,
    Value<int>? rowid,
  }) {
    return CorrectiveActionsCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      auditId: auditId ?? this.auditId,
      fieldId: fieldId ?? this.fieldId,
      auditTitle: auditTitle ?? this.auditTitle,
      siteName: siteName ?? this.siteName,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      dueDate: dueDate ?? this.dueDate,
      proofNote: proofNote ?? this.proofNote,
      sendBackReason: sendBackReason ?? this.sendBackReason,
      createdBy: createdBy ?? this.createdBy,
      createdByName: createdByName ?? this.createdByName,
      updatedAt: updatedAt ?? this.updatedAt,
      pendingTransition: pendingTransition ?? this.pendingTransition,
      pendingNote: pendingNote ?? this.pendingNote,
      dirty: dirty ?? this.dirty,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      syncError: syncError ?? this.syncError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (auditId.present) {
      map['audit_id'] = Variable<String>(auditId.value);
    }
    if (fieldId.present) {
      map['field_id'] = Variable<String>(fieldId.value);
    }
    if (auditTitle.present) {
      map['audit_title'] = Variable<String>(auditTitle.value);
    }
    if (siteName.present) {
      map['site_name'] = Variable<String>(siteName.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (priority.present) {
      map['priority'] = Variable<String>(priority.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (ownerName.present) {
      map['owner_name'] = Variable<String>(ownerName.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<String>(dueDate.value);
    }
    if (proofNote.present) {
      map['proof_note'] = Variable<String>(proofNote.value);
    }
    if (sendBackReason.present) {
      map['send_back_reason'] = Variable<String>(sendBackReason.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (createdByName.present) {
      map['created_by_name'] = Variable<String>(createdByName.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (pendingTransition.present) {
      map['pending_transition'] = Variable<String>(pendingTransition.value);
    }
    if (pendingNote.present) {
      map['pending_note'] = Variable<String>(pendingNote.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<String>(serverUpdatedAt.value);
    }
    if (syncError.present) {
      map['sync_error'] = Variable<String>(syncError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CorrectiveActionsCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('auditId: $auditId, ')
          ..write('fieldId: $fieldId, ')
          ..write('auditTitle: $auditTitle, ')
          ..write('siteName: $siteName, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('priority: $priority, ')
          ..write('status: $status, ')
          ..write('ownerId: $ownerId, ')
          ..write('ownerName: $ownerName, ')
          ..write('dueDate: $dueDate, ')
          ..write('proofNote: $proofNote, ')
          ..write('sendBackReason: $sendBackReason, ')
          ..write('createdBy: $createdBy, ')
          ..write('createdByName: $createdByName, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('pendingTransition: $pendingTransition, ')
          ..write('pendingNote: $pendingNote, ')
          ..write('dirty: $dirty, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('syncError: $syncError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SitesTable sites = $SitesTable(this);
  late final $FormsTable forms = $FormsTable(this);
  late final $KvEntriesTable kvEntries = $KvEntriesTable(this);
  late final $AuditsTable audits = $AuditsTable(this);
  late final $AttachmentsTable attachments = $AttachmentsTable(this);
  late final $CorrectiveActionsTable correctiveActions = $CorrectiveActionsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    sites,
    forms,
    kvEntries,
    audits,
    attachments,
    correctiveActions,
  ];
}

typedef $$SitesTableCreateCompanionBuilder = SitesCompanion Function({
  required String id,
  required String orgId,
  required String name,
  Value<String?> address,
  Value<int> rowid,
});
typedef $$SitesTableUpdateCompanionBuilder = SitesCompanion Function({
  Value<String> id,
  Value<String> orgId,
  Value<String> name,
  Value<String?> address,
  Value<int> rowid,
});

class $$SitesTableFilterComposer extends Composer<_$AppDatabase, $SitesTable> {
  $$SitesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => ColumnFilters(column));
}

class $$SitesTableOrderingComposer extends Composer<_$AppDatabase, $SitesTable> {
  $$SitesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => ColumnOrderings(column));
}

class $$SitesTableAnnotationComposer extends Composer<_$AppDatabase, $SitesTable> {
  $$SitesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);
}

class $$SitesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SitesTable,
          SiteRow,
          $$SitesTableFilterComposer,
          $$SitesTableOrderingComposer,
          $$SitesTableAnnotationComposer,
          $$SitesTableCreateCompanionBuilder,
          $$SitesTableUpdateCompanionBuilder,
          (SiteRow, BaseReferences<_$AppDatabase, $SitesTable, SiteRow>),
          SiteRow,
          PrefetchHooks Function()
        > {
  $$SitesTableTableManager(_$AppDatabase db, $SitesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SitesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SitesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SitesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> orgId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String?> address = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SitesCompanion(id: id, orgId: orgId, name: name, address: address, rowid: rowid),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String name,
                Value<String?> address = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SitesCompanion.insert(
                id: id,
                orgId: orgId,
                name: name,
                address: address,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SitesTable, SiteRow>(table),
                  BaseReferences<_$AppDatabase, $SitesTable, SiteRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SitesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SitesTable,
      SiteRow,
      $$SitesTableFilterComposer,
      $$SitesTableOrderingComposer,
      $$SitesTableAnnotationComposer,
      $$SitesTableCreateCompanionBuilder,
      $$SitesTableUpdateCompanionBuilder,
      (SiteRow, BaseReferences<_$AppDatabase, $SitesTable, SiteRow>),
      SiteRow,
      PrefetchHooks Function()
    >;
typedef $$FormsTableCreateCompanionBuilder = FormsCompanion Function({
  required String formId,
  required String orgId,
  required String versionId,
  required int version,
  required String title,
  required String definition,
  required DateTime publishedAt,
  Value<int> rowid,
});
typedef $$FormsTableUpdateCompanionBuilder = FormsCompanion Function({
  Value<String> formId,
  Value<String> orgId,
  Value<String> versionId,
  Value<int> version,
  Value<String> title,
  Value<String> definition,
  Value<DateTime> publishedAt,
  Value<int> rowid,
});

class $$FormsTableFilterComposer extends Composer<_$AppDatabase, $FormsTable> {
  $$FormsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get formId =>
      $composableBuilder(column: $table.formId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get versionId =>
      $composableBuilder(column: $table.versionId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get definition =>
      $composableBuilder(column: $table.definition, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get publishedAt =>
      $composableBuilder(column: $table.publishedAt, builder: (column) => ColumnFilters(column));
}

class $$FormsTableOrderingComposer extends Composer<_$AppDatabase, $FormsTable> {
  $$FormsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get formId =>
      $composableBuilder(column: $table.formId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get versionId =>
      $composableBuilder(column: $table.versionId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get definition =>
      $composableBuilder(column: $table.definition, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get publishedAt =>
      $composableBuilder(column: $table.publishedAt, builder: (column) => ColumnOrderings(column));
}

class $$FormsTableAnnotationComposer extends Composer<_$AppDatabase, $FormsTable> {
  $$FormsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get formId =>
      $composableBuilder(column: $table.formId, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get versionId =>
      $composableBuilder(column: $table.versionId, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get definition =>
      $composableBuilder(column: $table.definition, builder: (column) => column);

  GeneratedColumn<DateTime> get publishedAt =>
      $composableBuilder(column: $table.publishedAt, builder: (column) => column);
}

class $$FormsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FormsTable,
          FormRow,
          $$FormsTableFilterComposer,
          $$FormsTableOrderingComposer,
          $$FormsTableAnnotationComposer,
          $$FormsTableCreateCompanionBuilder,
          $$FormsTableUpdateCompanionBuilder,
          (FormRow, BaseReferences<_$AppDatabase, $FormsTable, FormRow>),
          FormRow,
          PrefetchHooks Function()
        > {
  $$FormsTableTableManager(_$AppDatabase db, $FormsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$FormsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$FormsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$FormsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> formId = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> versionId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> definition = const Value.absent(),
                Value<DateTime> publishedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FormsCompanion(
                formId: formId,
                orgId: orgId,
                versionId: versionId,
                version: version,
                title: title,
                definition: definition,
                publishedAt: publishedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String formId,
                required String orgId,
                required String versionId,
                required int version,
                required String title,
                required String definition,
                required DateTime publishedAt,
                Value<int> rowid = const Value.absent(),
              }) => FormsCompanion.insert(
                formId: formId,
                orgId: orgId,
                versionId: versionId,
                version: version,
                title: title,
                definition: definition,
                publishedAt: publishedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FormsTable, FormRow>(table),
                  BaseReferences<_$AppDatabase, $FormsTable, FormRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FormsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FormsTable,
      FormRow,
      $$FormsTableFilterComposer,
      $$FormsTableOrderingComposer,
      $$FormsTableAnnotationComposer,
      $$FormsTableCreateCompanionBuilder,
      $$FormsTableUpdateCompanionBuilder,
      (FormRow, BaseReferences<_$AppDatabase, $FormsTable, FormRow>),
      FormRow,
      PrefetchHooks Function()
    >;
typedef $$KvEntriesTableCreateCompanionBuilder = KvEntriesCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$KvEntriesTableUpdateCompanionBuilder = KvEntriesCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$KvEntriesTableFilterComposer extends Composer<_$AppDatabase, $KvEntriesTable> {
  $$KvEntriesTableFilterComposer({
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
}

class $$KvEntriesTableOrderingComposer extends Composer<_$AppDatabase, $KvEntriesTable> {
  $$KvEntriesTableOrderingComposer({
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
}

class $$KvEntriesTableAnnotationComposer extends Composer<_$AppDatabase, $KvEntriesTable> {
  $$KvEntriesTableAnnotationComposer({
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
}

class $$KvEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KvEntriesTable,
          KvRow,
          $$KvEntriesTableFilterComposer,
          $$KvEntriesTableOrderingComposer,
          $$KvEntriesTableAnnotationComposer,
          $$KvEntriesTableCreateCompanionBuilder,
          $$KvEntriesTableUpdateCompanionBuilder,
          (KvRow, BaseReferences<_$AppDatabase, $KvEntriesTable, KvRow>),
          KvRow,
          PrefetchHooks Function()
        > {
  $$KvEntriesTableTableManager(_$AppDatabase db, $KvEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$KvEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$KvEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KvEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => KvEntriesCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => KvEntriesCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KvEntriesTable, KvRow>(table),
                  BaseReferences<_$AppDatabase, $KvEntriesTable, KvRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$KvEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KvEntriesTable,
      KvRow,
      $$KvEntriesTableFilterComposer,
      $$KvEntriesTableOrderingComposer,
      $$KvEntriesTableAnnotationComposer,
      $$KvEntriesTableCreateCompanionBuilder,
      $$KvEntriesTableUpdateCompanionBuilder,
      (KvRow, BaseReferences<_$AppDatabase, $KvEntriesTable, KvRow>),
      KvRow,
      PrefetchHooks Function()
    >;
typedef $$AuditsTableCreateCompanionBuilder = AuditsCompanion Function({
  required String id,
  required String orgId,
  required String formId,
  required String formVersionId,
  required String formTitle,
  required String definition,
  Value<String?> siteId,
  Value<String?> siteName,
  required String status,
  Value<String> answers,
  Value<String> evidence,
  Value<double?> scorePercent,
  Value<String?> gradeLabel,
  Value<String?> gradeColor,
  Value<bool> autoFailed,
  required String createdBy,
  required String createdByName,
  required DateTime startedAt,
  required DateTime updatedAt,
  Value<DateTime?> submittedAt,
  Value<bool> dirty,
  Value<String?> serverUpdatedAt,
  Value<String?> syncError,
  Value<int> rowid,
});
typedef $$AuditsTableUpdateCompanionBuilder = AuditsCompanion Function({
  Value<String> id,
  Value<String> orgId,
  Value<String> formId,
  Value<String> formVersionId,
  Value<String> formTitle,
  Value<String> definition,
  Value<String?> siteId,
  Value<String?> siteName,
  Value<String> status,
  Value<String> answers,
  Value<String> evidence,
  Value<double?> scorePercent,
  Value<String?> gradeLabel,
  Value<String?> gradeColor,
  Value<bool> autoFailed,
  Value<String> createdBy,
  Value<String> createdByName,
  Value<DateTime> startedAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> submittedAt,
  Value<bool> dirty,
  Value<String?> serverUpdatedAt,
  Value<String?> syncError,
  Value<int> rowid,
});

class $$AuditsTableFilterComposer extends Composer<_$AppDatabase, $AuditsTable> {
  $$AuditsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get formId =>
      $composableBuilder(column: $table.formId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get formVersionId =>
      $composableBuilder(column: $table.formVersionId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get formTitle =>
      $composableBuilder(column: $table.formTitle, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get definition =>
      $composableBuilder(column: $table.definition, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get siteId =>
      $composableBuilder(column: $table.siteId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get siteName =>
      $composableBuilder(column: $table.siteName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get answers =>
      $composableBuilder(column: $table.answers, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get evidence =>
      $composableBuilder(column: $table.evidence, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get scorePercent =>
      $composableBuilder(column: $table.scorePercent, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get gradeLabel =>
      $composableBuilder(column: $table.gradeLabel, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get gradeColor =>
      $composableBuilder(column: $table.gradeColor, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get autoFailed =>
      $composableBuilder(column: $table.autoFailed, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdByName =>
      $composableBuilder(column: $table.createdByName, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get submittedAt =>
      $composableBuilder(column: $table.submittedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncError =>
      $composableBuilder(column: $table.syncError, builder: (column) => ColumnFilters(column));
}

class $$AuditsTableOrderingComposer extends Composer<_$AppDatabase, $AuditsTable> {
  $$AuditsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get formId =>
      $composableBuilder(column: $table.formId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get formVersionId => $composableBuilder(
    column: $table.formVersionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get formTitle =>
      $composableBuilder(column: $table.formTitle, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get definition =>
      $composableBuilder(column: $table.definition, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get siteId =>
      $composableBuilder(column: $table.siteId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get siteName =>
      $composableBuilder(column: $table.siteName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get answers =>
      $composableBuilder(column: $table.answers, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get evidence =>
      $composableBuilder(column: $table.evidence, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get scorePercent =>
      $composableBuilder(column: $table.scorePercent, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gradeLabel =>
      $composableBuilder(column: $table.gradeLabel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gradeColor =>
      $composableBuilder(column: $table.gradeColor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get autoFailed =>
      $composableBuilder(column: $table.autoFailed, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdByName => $composableBuilder(
    column: $table.createdByName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get submittedAt =>
      $composableBuilder(column: $table.submittedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncError =>
      $composableBuilder(column: $table.syncError, builder: (column) => ColumnOrderings(column));
}

class $$AuditsTableAnnotationComposer extends Composer<_$AppDatabase, $AuditsTable> {
  $$AuditsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get formId =>
      $composableBuilder(column: $table.formId, builder: (column) => column);

  GeneratedColumn<String> get formVersionId =>
      $composableBuilder(column: $table.formVersionId, builder: (column) => column);

  GeneratedColumn<String> get formTitle =>
      $composableBuilder(column: $table.formTitle, builder: (column) => column);

  GeneratedColumn<String> get definition =>
      $composableBuilder(column: $table.definition, builder: (column) => column);

  GeneratedColumn<String> get siteId =>
      $composableBuilder(column: $table.siteId, builder: (column) => column);

  GeneratedColumn<String> get siteName =>
      $composableBuilder(column: $table.siteName, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get answers =>
      $composableBuilder(column: $table.answers, builder: (column) => column);

  GeneratedColumn<String> get evidence =>
      $composableBuilder(column: $table.evidence, builder: (column) => column);

  GeneratedColumn<double> get scorePercent =>
      $composableBuilder(column: $table.scorePercent, builder: (column) => column);

  GeneratedColumn<String> get gradeLabel =>
      $composableBuilder(column: $table.gradeLabel, builder: (column) => column);

  GeneratedColumn<String> get gradeColor =>
      $composableBuilder(column: $table.gradeColor, builder: (column) => column);

  GeneratedColumn<bool> get autoFailed =>
      $composableBuilder(column: $table.autoFailed, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get createdByName =>
      $composableBuilder(column: $table.createdByName, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get submittedAt =>
      $composableBuilder(column: $table.submittedAt, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);

  GeneratedColumn<String> get serverUpdatedAt =>
      $composableBuilder(column: $table.serverUpdatedAt, builder: (column) => column);

  GeneratedColumn<String> get syncError =>
      $composableBuilder(column: $table.syncError, builder: (column) => column);
}

class $$AuditsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AuditsTable,
          AuditRow,
          $$AuditsTableFilterComposer,
          $$AuditsTableOrderingComposer,
          $$AuditsTableAnnotationComposer,
          $$AuditsTableCreateCompanionBuilder,
          $$AuditsTableUpdateCompanionBuilder,
          (AuditRow, BaseReferences<_$AppDatabase, $AuditsTable, AuditRow>),
          AuditRow,
          PrefetchHooks Function()
        > {
  $$AuditsTableTableManager(_$AppDatabase db, $AuditsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AuditsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AuditsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AuditsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> formId = const Value.absent(),
                Value<String> formVersionId = const Value.absent(),
                Value<String> formTitle = const Value.absent(),
                Value<String> definition = const Value.absent(),
                Value<String?> siteId = const Value.absent(),
                Value<String?> siteName = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> answers = const Value.absent(),
                Value<String> evidence = const Value.absent(),
                Value<double?> scorePercent = const Value.absent(),
                Value<String?> gradeLabel = const Value.absent(),
                Value<String?> gradeColor = const Value.absent(),
                Value<bool> autoFailed = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String> createdByName = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> submittedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<String?> serverUpdatedAt = const Value.absent(),
                Value<String?> syncError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AuditsCompanion(
                id: id,
                orgId: orgId,
                formId: formId,
                formVersionId: formVersionId,
                formTitle: formTitle,
                definition: definition,
                siteId: siteId,
                siteName: siteName,
                status: status,
                answers: answers,
                evidence: evidence,
                scorePercent: scorePercent,
                gradeLabel: gradeLabel,
                gradeColor: gradeColor,
                autoFailed: autoFailed,
                createdBy: createdBy,
                createdByName: createdByName,
                startedAt: startedAt,
                updatedAt: updatedAt,
                submittedAt: submittedAt,
                dirty: dirty,
                serverUpdatedAt: serverUpdatedAt,
                syncError: syncError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String formId,
                required String formVersionId,
                required String formTitle,
                required String definition,
                Value<String?> siteId = const Value.absent(),
                Value<String?> siteName = const Value.absent(),
                required String status,
                Value<String> answers = const Value.absent(),
                Value<String> evidence = const Value.absent(),
                Value<double?> scorePercent = const Value.absent(),
                Value<String?> gradeLabel = const Value.absent(),
                Value<String?> gradeColor = const Value.absent(),
                Value<bool> autoFailed = const Value.absent(),
                required String createdBy,
                required String createdByName,
                required DateTime startedAt,
                required DateTime updatedAt,
                Value<DateTime?> submittedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<String?> serverUpdatedAt = const Value.absent(),
                Value<String?> syncError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AuditsCompanion.insert(
                id: id,
                orgId: orgId,
                formId: formId,
                formVersionId: formVersionId,
                formTitle: formTitle,
                definition: definition,
                siteId: siteId,
                siteName: siteName,
                status: status,
                answers: answers,
                evidence: evidence,
                scorePercent: scorePercent,
                gradeLabel: gradeLabel,
                gradeColor: gradeColor,
                autoFailed: autoFailed,
                createdBy: createdBy,
                createdByName: createdByName,
                startedAt: startedAt,
                updatedAt: updatedAt,
                submittedAt: submittedAt,
                dirty: dirty,
                serverUpdatedAt: serverUpdatedAt,
                syncError: syncError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AuditsTable, AuditRow>(table),
                  BaseReferences<_$AppDatabase, $AuditsTable, AuditRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AuditsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AuditsTable,
      AuditRow,
      $$AuditsTableFilterComposer,
      $$AuditsTableOrderingComposer,
      $$AuditsTableAnnotationComposer,
      $$AuditsTableCreateCompanionBuilder,
      $$AuditsTableUpdateCompanionBuilder,
      (AuditRow, BaseReferences<_$AppDatabase, $AuditsTable, AuditRow>),
      AuditRow,
      PrefetchHooks Function()
    >;
typedef $$AttachmentsTableCreateCompanionBuilder = AttachmentsCompanion Function({
  required String id,
  required String orgId,
  required String auditId,
  required String fieldId,
  required String kind,
  required String mime,
  required Uint8List bytes,
  required int size,
  required DateTime createdAt,
  Value<String?> actionId,
  Value<bool> uploaded,
  Value<int> rowid,
});
typedef $$AttachmentsTableUpdateCompanionBuilder = AttachmentsCompanion Function({
  Value<String> id,
  Value<String> orgId,
  Value<String> auditId,
  Value<String> fieldId,
  Value<String> kind,
  Value<String> mime,
  Value<Uint8List> bytes,
  Value<int> size,
  Value<DateTime> createdAt,
  Value<String?> actionId,
  Value<bool> uploaded,
  Value<int> rowid,
});

class $$AttachmentsTableFilterComposer extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get auditId =>
      $composableBuilder(column: $table.auditId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fieldId =>
      $composableBuilder(column: $table.fieldId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => ColumnFilters(column));

  ColumnFilters<Uint8List> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get size =>
      $composableBuilder(column: $table.size, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get actionId =>
      $composableBuilder(column: $table.actionId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => ColumnFilters(column));
}

class $$AttachmentsTableOrderingComposer extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get auditId =>
      $composableBuilder(column: $table.auditId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fieldId =>
      $composableBuilder(column: $table.fieldId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<Uint8List> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get size =>
      $composableBuilder(column: $table.size, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get actionId =>
      $composableBuilder(column: $table.actionId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => ColumnOrderings(column));
}

class $$AttachmentsTableAnnotationComposer extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get auditId =>
      $composableBuilder(column: $table.auditId, builder: (column) => column);

  GeneratedColumn<String> get fieldId =>
      $composableBuilder(column: $table.fieldId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => column);

  GeneratedColumn<Uint8List> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);

  GeneratedColumn<int> get size =>
      $composableBuilder(column: $table.size, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get actionId =>
      $composableBuilder(column: $table.actionId, builder: (column) => column);

  GeneratedColumn<bool> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => column);
}

class $$AttachmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AttachmentsTable,
          AttachmentRow,
          $$AttachmentsTableFilterComposer,
          $$AttachmentsTableOrderingComposer,
          $$AttachmentsTableAnnotationComposer,
          $$AttachmentsTableCreateCompanionBuilder,
          $$AttachmentsTableUpdateCompanionBuilder,
          (AttachmentRow, BaseReferences<_$AppDatabase, $AttachmentsTable, AttachmentRow>),
          AttachmentRow,
          PrefetchHooks Function()
        > {
  $$AttachmentsTableTableManager(_$AppDatabase db, $AttachmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AttachmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AttachmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AttachmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> auditId = const Value.absent(),
                Value<String> fieldId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> mime = const Value.absent(),
                Value<Uint8List> bytes = const Value.absent(),
                Value<int> size = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> actionId = const Value.absent(),
                Value<bool> uploaded = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AttachmentsCompanion(
                id: id,
                orgId: orgId,
                auditId: auditId,
                fieldId: fieldId,
                kind: kind,
                mime: mime,
                bytes: bytes,
                size: size,
                createdAt: createdAt,
                actionId: actionId,
                uploaded: uploaded,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String auditId,
                required String fieldId,
                required String kind,
                required String mime,
                required Uint8List bytes,
                required int size,
                required DateTime createdAt,
                Value<String?> actionId = const Value.absent(),
                Value<bool> uploaded = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AttachmentsCompanion.insert(
                id: id,
                orgId: orgId,
                auditId: auditId,
                fieldId: fieldId,
                kind: kind,
                mime: mime,
                bytes: bytes,
                size: size,
                createdAt: createdAt,
                actionId: actionId,
                uploaded: uploaded,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AttachmentsTable, AttachmentRow>(table),
                  BaseReferences<_$AppDatabase, $AttachmentsTable, AttachmentRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AttachmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AttachmentsTable,
      AttachmentRow,
      $$AttachmentsTableFilterComposer,
      $$AttachmentsTableOrderingComposer,
      $$AttachmentsTableAnnotationComposer,
      $$AttachmentsTableCreateCompanionBuilder,
      $$AttachmentsTableUpdateCompanionBuilder,
      (AttachmentRow, BaseReferences<_$AppDatabase, $AttachmentsTable, AttachmentRow>),
      AttachmentRow,
      PrefetchHooks Function()
    >;
typedef $$CorrectiveActionsTableCreateCompanionBuilder = CorrectiveActionsCompanion Function({
  required String id,
  required String orgId,
  required String auditId,
  Value<String?> fieldId,
  Value<String?> auditTitle,
  Value<String?> siteName,
  required String title,
  Value<String?> description,
  Value<String> priority,
  Value<String> status,
  Value<String?> ownerId,
  Value<String?> ownerName,
  Value<String?> dueDate,
  Value<String?> proofNote,
  Value<String?> sendBackReason,
  required String createdBy,
  required String createdByName,
  required DateTime updatedAt,
  Value<String?> pendingTransition,
  Value<String?> pendingNote,
  Value<bool> dirty,
  Value<String?> serverUpdatedAt,
  Value<String?> syncError,
  Value<int> rowid,
});
typedef $$CorrectiveActionsTableUpdateCompanionBuilder = CorrectiveActionsCompanion Function({
  Value<String> id,
  Value<String> orgId,
  Value<String> auditId,
  Value<String?> fieldId,
  Value<String?> auditTitle,
  Value<String?> siteName,
  Value<String> title,
  Value<String?> description,
  Value<String> priority,
  Value<String> status,
  Value<String?> ownerId,
  Value<String?> ownerName,
  Value<String?> dueDate,
  Value<String?> proofNote,
  Value<String?> sendBackReason,
  Value<String> createdBy,
  Value<String> createdByName,
  Value<DateTime> updatedAt,
  Value<String?> pendingTransition,
  Value<String?> pendingNote,
  Value<bool> dirty,
  Value<String?> serverUpdatedAt,
  Value<String?> syncError,
  Value<int> rowid,
});

class $$CorrectiveActionsTableFilterComposer
    extends Composer<_$AppDatabase, $CorrectiveActionsTable> {
  $$CorrectiveActionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get auditId =>
      $composableBuilder(column: $table.auditId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fieldId =>
      $composableBuilder(column: $table.fieldId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get auditTitle =>
      $composableBuilder(column: $table.auditTitle, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get siteName =>
      $composableBuilder(column: $table.siteName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ownerName =>
      $composableBuilder(column: $table.ownerName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get proofNote =>
      $composableBuilder(column: $table.proofNote, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sendBackReason =>
      $composableBuilder(column: $table.sendBackReason, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdByName =>
      $composableBuilder(column: $table.createdByName, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get pendingTransition => $composableBuilder(
    column: $table.pendingTransition,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pendingNote =>
      $composableBuilder(column: $table.pendingNote, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncError =>
      $composableBuilder(column: $table.syncError, builder: (column) => ColumnFilters(column));
}

class $$CorrectiveActionsTableOrderingComposer
    extends Composer<_$AppDatabase, $CorrectiveActionsTable> {
  $$CorrectiveActionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get auditId =>
      $composableBuilder(column: $table.auditId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fieldId =>
      $composableBuilder(column: $table.fieldId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get auditTitle =>
      $composableBuilder(column: $table.auditTitle, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get siteName =>
      $composableBuilder(column: $table.siteName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ownerName =>
      $composableBuilder(column: $table.ownerName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get proofNote =>
      $composableBuilder(column: $table.proofNote, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sendBackReason => $composableBuilder(
    column: $table.sendBackReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdByName => $composableBuilder(
    column: $table.createdByName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get pendingTransition => $composableBuilder(
    column: $table.pendingTransition,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pendingNote =>
      $composableBuilder(column: $table.pendingNote, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncError =>
      $composableBuilder(column: $table.syncError, builder: (column) => ColumnOrderings(column));
}

class $$CorrectiveActionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CorrectiveActionsTable> {
  $$CorrectiveActionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get auditId =>
      $composableBuilder(column: $table.auditId, builder: (column) => column);

  GeneratedColumn<String> get fieldId =>
      $composableBuilder(column: $table.fieldId, builder: (column) => column);

  GeneratedColumn<String> get auditTitle =>
      $composableBuilder(column: $table.auditTitle, builder: (column) => column);

  GeneratedColumn<String> get siteName =>
      $composableBuilder(column: $table.siteName, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get ownerName =>
      $composableBuilder(column: $table.ownerName, builder: (column) => column);

  GeneratedColumn<String> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<String> get proofNote =>
      $composableBuilder(column: $table.proofNote, builder: (column) => column);

  GeneratedColumn<String> get sendBackReason =>
      $composableBuilder(column: $table.sendBackReason, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get createdByName =>
      $composableBuilder(column: $table.createdByName, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get pendingTransition =>
      $composableBuilder(column: $table.pendingTransition, builder: (column) => column);

  GeneratedColumn<String> get pendingNote =>
      $composableBuilder(column: $table.pendingNote, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);

  GeneratedColumn<String> get serverUpdatedAt =>
      $composableBuilder(column: $table.serverUpdatedAt, builder: (column) => column);

  GeneratedColumn<String> get syncError =>
      $composableBuilder(column: $table.syncError, builder: (column) => column);
}

class $$CorrectiveActionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CorrectiveActionsTable,
          ActionRow,
          $$CorrectiveActionsTableFilterComposer,
          $$CorrectiveActionsTableOrderingComposer,
          $$CorrectiveActionsTableAnnotationComposer,
          $$CorrectiveActionsTableCreateCompanionBuilder,
          $$CorrectiveActionsTableUpdateCompanionBuilder,
          (ActionRow, BaseReferences<_$AppDatabase, $CorrectiveActionsTable, ActionRow>),
          ActionRow,
          PrefetchHooks Function()
        > {
  $$CorrectiveActionsTableTableManager(_$AppDatabase db, $CorrectiveActionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CorrectiveActionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CorrectiveActionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CorrectiveActionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> auditId = const Value.absent(),
                Value<String?> fieldId = const Value.absent(),
                Value<String?> auditTitle = const Value.absent(),
                Value<String?> siteName = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> priority = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> ownerId = const Value.absent(),
                Value<String?> ownerName = const Value.absent(),
                Value<String?> dueDate = const Value.absent(),
                Value<String?> proofNote = const Value.absent(),
                Value<String?> sendBackReason = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String> createdByName = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> pendingTransition = const Value.absent(),
                Value<String?> pendingNote = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<String?> serverUpdatedAt = const Value.absent(),
                Value<String?> syncError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CorrectiveActionsCompanion(
                id: id,
                orgId: orgId,
                auditId: auditId,
                fieldId: fieldId,
                auditTitle: auditTitle,
                siteName: siteName,
                title: title,
                description: description,
                priority: priority,
                status: status,
                ownerId: ownerId,
                ownerName: ownerName,
                dueDate: dueDate,
                proofNote: proofNote,
                sendBackReason: sendBackReason,
                createdBy: createdBy,
                createdByName: createdByName,
                updatedAt: updatedAt,
                pendingTransition: pendingTransition,
                pendingNote: pendingNote,
                dirty: dirty,
                serverUpdatedAt: serverUpdatedAt,
                syncError: syncError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String auditId,
                Value<String?> fieldId = const Value.absent(),
                Value<String?> auditTitle = const Value.absent(),
                Value<String?> siteName = const Value.absent(),
                required String title,
                Value<String?> description = const Value.absent(),
                Value<String> priority = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> ownerId = const Value.absent(),
                Value<String?> ownerName = const Value.absent(),
                Value<String?> dueDate = const Value.absent(),
                Value<String?> proofNote = const Value.absent(),
                Value<String?> sendBackReason = const Value.absent(),
                required String createdBy,
                required String createdByName,
                required DateTime updatedAt,
                Value<String?> pendingTransition = const Value.absent(),
                Value<String?> pendingNote = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<String?> serverUpdatedAt = const Value.absent(),
                Value<String?> syncError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CorrectiveActionsCompanion.insert(
                id: id,
                orgId: orgId,
                auditId: auditId,
                fieldId: fieldId,
                auditTitle: auditTitle,
                siteName: siteName,
                title: title,
                description: description,
                priority: priority,
                status: status,
                ownerId: ownerId,
                ownerName: ownerName,
                dueDate: dueDate,
                proofNote: proofNote,
                sendBackReason: sendBackReason,
                createdBy: createdBy,
                createdByName: createdByName,
                updatedAt: updatedAt,
                pendingTransition: pendingTransition,
                pendingNote: pendingNote,
                dirty: dirty,
                serverUpdatedAt: serverUpdatedAt,
                syncError: syncError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CorrectiveActionsTable, ActionRow>(table),
                  BaseReferences<_$AppDatabase, $CorrectiveActionsTable, ActionRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CorrectiveActionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CorrectiveActionsTable,
      ActionRow,
      $$CorrectiveActionsTableFilterComposer,
      $$CorrectiveActionsTableOrderingComposer,
      $$CorrectiveActionsTableAnnotationComposer,
      $$CorrectiveActionsTableCreateCompanionBuilder,
      $$CorrectiveActionsTableUpdateCompanionBuilder,
      (ActionRow, BaseReferences<_$AppDatabase, $CorrectiveActionsTable, ActionRow>),
      ActionRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SitesTableTableManager get sites => $$SitesTableTableManager(_db, _db.sites);
  $$FormsTableTableManager get forms => $$FormsTableTableManager(_db, _db.forms);
  $$KvEntriesTableTableManager get kvEntries => $$KvEntriesTableTableManager(_db, _db.kvEntries);
  $$AuditsTableTableManager get audits => $$AuditsTableTableManager(_db, _db.audits);
  $$AttachmentsTableTableManager get attachments =>
      $$AttachmentsTableTableManager(_db, _db.attachments);
  $$CorrectiveActionsTableTableManager get correctiveActions =>
      $$CorrectiveActionsTableTableManager(_db, _db.correctiveActions);
}
