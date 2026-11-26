import 'package:flutter/foundation.dart';

/// Your role in an organization, weakest first (same as the server).
enum OrgRole {
  inspector,
  admin,
  owner;

  static OrgRole fromName(Object? name) =>
      values.where((r) => r.name == name).firstOrNull ?? inspector;

  bool get isAdmin => index >= admin.index;
  String get label => '${name[0].toUpperCase()}${name.substring(1)}';
}

@immutable
class AppUser {
  const AppUser({required this.id, required this.email, required this.name});

  factory AppUser.fromJson(Map<String, Object?> json) => AppUser(
    id: json['id']! as String,
    email: json['email']! as String,
    name: json['name']! as String,
  );

  final String id;
  final String email;
  final String name;
}

@immutable
class OrgMembership {
  const OrgMembership({required this.id, required this.name, required this.role});

  factory OrgMembership.fromJson(Map<String, Object?> json) => OrgMembership(
    id: json['id']! as String,
    name: json['name']! as String,
    role: OrgRole.fromName(json['role']),
  );

  final String id;
  final String name;
  final OrgRole role;
}

/// Who is signed in, their organizations, and which one is active.
@immutable
class Session {
  const Session({required this.user, required this.orgs, this.currentOrgId});

  final AppUser user;
  final List<OrgMembership> orgs;
  final String? currentOrgId;

  OrgMembership? get currentOrg => orgs.where((o) => o.id == currentOrgId).firstOrNull;

  Session copyWith({List<OrgMembership>? orgs, String? currentOrgId}) =>
      Session(user: user, orgs: orgs ?? this.orgs, currentOrgId: currentOrgId ?? this.currentOrgId);
}
