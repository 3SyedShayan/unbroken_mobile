import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:unbroken_mobile/services/firebase/collections.dart';

part 'auth_user.freezed.dart';
part 'auth_user.g.dart';

@freezed
abstract class AuthUser with _$AuthUser {
  const AuthUser._();

  const factory AuthUser({
    required String uid,
    String? email,
    String? displayName,
    String? photoUrl,
  }) = _AuthUser;

  String? get firestoreDocumentId => Collections.userDocumentId(email);

  factory AuthUser.fromJson(Map<String, dynamic> json) =>
      _$AuthUserFromJson(json);
}

