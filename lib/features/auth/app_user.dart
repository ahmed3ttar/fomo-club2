import 'package:cloud_firestore/cloud_firestore.dart';

enum AppRole {
  employee,
  pantry,
  admin;

  static AppRole fromWire(Object? value) {
    return switch (value?.toString().toLowerCase()) {
      'pantry' || 'office_boy' || 'officeboy' => AppRole.pantry,
      'admin' => AppRole.admin,
      _ => AppRole.employee,
    };
  }

  String get wireName => name;

  String get label => switch (this) {
    AppRole.employee => 'موظف',
    AppRole.pantry => 'فريق البانتري',
    AppRole.admin => 'أدمن',
  };

  String get description => switch (this) {
    AppRole.employee => 'يطلب ويتابع أوردراته',
    AppRole.pantry => 'يمشي الطابور ويحدّث المخزون',
    AppRole.admin => 'يتحكم في الفريق والمنيو والمخزون',
  };
}

class AppUserProfile {
  const AppUserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    required this.isActive,
    this.desk,
  });

  final String uid;
  final String email;
  final String displayName;
  final AppRole role;
  final bool isActive;
  final String? desk;

  factory AppUserProfile.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    final email = (data['email'] as String? ?? '').trim();
    final fallbackName = email.isEmpty ? 'FOMO MEMBER' : email.split('@').first;

    return AppUserProfile(
      uid: snapshot.id,
      email: email,
      displayName: (data['display_name'] as String? ?? fallbackName).trim(),
      role: AppRole.fromWire(data['role']),
      // Access is intentionally fail-closed: only the Firestore Boolean true
      // activates a profile. Missing fields and the text "true" stay pending.
      isActive: data['active'] == true,
      desk: (data['desk'] as String?)?.trim(),
    );
  }

  String get greetingName {
    final name = displayName.trim();
    return (name.isEmpty ? email.split('@').first : name).toUpperCase();
  }
}
