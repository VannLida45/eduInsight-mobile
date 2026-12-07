import '../../../../core/utils/json_helpers.dart';

class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.requiresPasswordChange,
  });

  final String accessToken;
  final String refreshToken;
  final bool requiresPasswordChange;

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    return AuthTokens(
      accessToken: JsonHelpers.str(json, ['accessToken']) ?? '',
      refreshToken: JsonHelpers.str(json, ['refreshToken']) ?? '',
      requiresPasswordChange:
          JsonHelpers.flag(json, ['requiresPasswordChange']) ?? false,
    );
  }
}

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.studentCode = '',
    this.faculty = '',
    this.department = '',
    this.major = '',
    this.yearLevel = '',
    this.classGroup = '',
    this.phone = '',
    this.gender = '',
    this.dateOfBirth = '',
    this.address = '',
    this.guardianName = '',
    this.guardianPhone = '',
    this.avatarUrl = '',
    this.status = 'Active',
    this.roles = const [],
    this.requiresPasswordChange = false,
  });

  final String id;
  final String name;
  final String email;
  final String studentCode;
  final String faculty;
  final String department;
  final String major;
  final String yearLevel;
  final String classGroup;
  final String phone;
  final String gender;
  final String dateOfBirth;
  final String address;
  final String guardianName;
  final String guardianPhone;
  final String avatarUrl;
  final String status;
  final List<String> roles;
  final bool requiresPasswordChange;

  String get initials => JsonHelpers.initials(name);

  String get programDisplay {
    if (major.isNotEmpty) return major;
    if (department.isNotEmpty) return department;
    if (faculty.isNotEmpty) return faculty;
    return 'Student';
  }

  String get yearAndClass {
    final y = yearLevel.isNotEmpty ? yearLevel : '';
    final c = classGroup.isNotEmpty ? classGroup : '';
    if (y.isNotEmpty && c.isNotEmpty) return '$y · $c';
    return y.isNotEmpty ? y : c;
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final data = JsonHelpers.asMap(json['data']);
    final user = JsonHelpers.asMap(json['user']);
    final student = JsonHelpers.asMap(json['student']);
    final profile = JsonHelpers.asMap(json['profile']);
    final merged = <String, dynamic>{
      ...data,
      ...profile,
      ...student,
      ...user,
      ...json,
    };

    final firstName = JsonHelpers.str(merged, ['firstName']) ?? '';
    final lastName = JsonHelpers.str(merged, ['lastName']) ?? '';
    final combinedName = '$firstName $lastName'.trim();
    final email = JsonHelpers.str(merged, ['email']) ?? '';
    final emailHandle =
        email.contains('@') ? email.split('@').first : email;

    final rolesRaw = merged['roles'];
    final roles = rolesRaw is List
        ? rolesRaw.map((e) => e.toString()).toList()
        : const <String>[];

    final yearNum = JsonHelpers.numInt(merged, ['yearLevel', 'year', 'currentYear']);
    final yearText = JsonHelpers.str(merged, ['yearLevelName', 'academicLevel']) ??
        (yearNum != null ? 'Year $yearNum' : (JsonHelpers.str(merged, ['yearLevel']) ?? ''));

    return UserModel(
      id: JsonHelpers.str(merged, ['id', 'userId', 'studentId']) ?? '',
      name: JsonHelpers.str(merged, ['fullName', 'name', 'displayName', 'username']) ??
          (combinedName.isNotEmpty
              ? combinedName
              : (emailHandle.isNotEmpty ? emailHandle : 'Student')),
      email: email,
      studentCode:
          JsonHelpers.str(merged, ['studentCode', 'code', 'studentNumber']) ?? '',
      faculty: JsonHelpers.str(merged, ['facultyName', 'faculty']) ?? '',
      department:
          JsonHelpers.str(merged, ['departmentName', 'department']) ?? '',
      major: JsonHelpers.str(merged, ['majorName', 'major', 'program']) ?? '',
      yearLevel: yearText,
      classGroup:
          JsonHelpers.str(merged, ['className', 'classGroup', 'section', 'cohort']) ??
              '',
      phone: JsonHelpers.str(merged, ['phone', 'phoneNumber']) ?? '',
      gender: JsonHelpers.str(merged, ['gender']) ?? '',
      dateOfBirth: JsonHelpers.str(merged, ['dateOfBirth', 'dob']) ?? '',
      address: JsonHelpers.str(merged, ['address']) ?? '',
      guardianName: JsonHelpers.str(merged, ['guardianName']) ?? '',
      guardianPhone: JsonHelpers.str(merged, ['guardianPhone']) ?? '',
      avatarUrl: JsonHelpers.str(merged, ['avatarUrl', 'avatar']) ?? '',
      status: JsonHelpers.str(merged, ['status']) ?? 'Active',
      roles: roles,
      requiresPasswordChange:
          JsonHelpers.flag(merged, ['requiresPasswordChange']) ?? false,
    );
  }
}
