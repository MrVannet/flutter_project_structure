/// The signed-in user, from `auth/me`.
///
/// The API also returns the password, bank card, social security number and
/// similar data. Those are left out on purpose: the app does not need them, so
/// it must not keep or show them.
class UserModel {
  final String? username;
  final String? firstName;
  final String? lastName;
  final String? image;
  final String? role;
  final String? email;
  final String? phone;
  final int? age;
  final String? gender;
  final DateTime? birthDate;
  final String? bloodGroup;
  final num? height;
  final num? weight;
  final String? address;
  final String? university;
  final String? companyName;
  final String? jobTitle;
  final String? department;

  const UserModel({
    this.username,
    this.firstName,
    this.lastName,
    this.image,
    this.role,
    this.email,
    this.phone,
    this.age,
    this.gender,
    this.birthDate,
    this.bloodGroup,
    this.height,
    this.weight,
    this.address,
    this.university,
    this.companyName,
    this.jobTitle,
    this.department,
  });

  /// Missing fields, or fields of an unexpected type, become null.
  factory UserModel.fromJson(Map<String, dynamic> json) {
    final address = _map(json['address']);
    final company = _map(json['company']);
    final age = json['age'];
    return UserModel(
      username: _text(json['username']),
      firstName: _text(json['firstName']),
      lastName: _text(json['lastName']),
      image: _text(json['image']),
      role: _text(json['role']),
      email: _text(json['email']),
      phone: _text(json['phone']),
      age: age is int ? age : null,
      gender: _text(json['gender']),
      birthDate: _date(json['birthDate']),
      bloodGroup: _text(json['bloodGroup']),
      height: _number(json['height']),
      weight: _number(json['weight']),
      address: _join([
        _text(address['address']),
        _text(address['city']),
        _text(address['state']),
        _text(address['postalCode']),
        _text(address['country']),
      ], ', '),
      university: _text(json['university']),
      companyName: _text(company['name']),
      jobTitle: _text(company['title']),
      department: _text(company['department']),
    );
  }

  /// A response without a username is not a user.
  bool get isValid => username != null;

  String get fullName => _join([firstName, lastName], ' ') ?? username ?? '';

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  static num? _number(Object? value) => value is num ? value : null;

  static Map<String, dynamic> _map(Object? value) =>
      value is Map<String, dynamic> ? value : const {};

  static String? _join(List<String?> parts, String separator) {
    final text = parts.nonNulls.join(separator);
    return text.isEmpty ? null : text;
  }

  /// The API sends dates without leading zeros ("1996-5-30"), which
  /// `DateTime.tryParse` does not accept.
  static DateTime? _date(Object? value) {
    final match = value is String
        ? RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(value)
        : null;
    if (match == null) return null;
    return DateTime(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    );
  }
}
