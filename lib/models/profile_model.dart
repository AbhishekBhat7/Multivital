class ProfileModel {
  final int? id;
  final String name;
  final String gender;
  final String email;
  final String phone;
  final int age;
  final String location;

  ProfileModel({
    this.id,
    required this.name,
    required this.gender,
    required this.email,
    required this.phone,
    required this.age,
    required this.location,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'gender': gender,
      'email': email,
      'phone': phone,
      'age': age,
      'location': location,
    };
  }

  factory ProfileModel.fromMap(Map<String, dynamic> map) {
    return ProfileModel(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      gender: map['gender'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      age: map['age'] as int? ?? 0,
      location: map['location'] as String? ?? '',
    );
  }

  factory ProfileModel.empty() {
    return ProfileModel(
      name: '',
      gender: '',
      email: '',
      phone: '',
      age: 0,
      location: '',
    );
  }

  bool get isEmpty =>
      name.isEmpty &&
      gender.isEmpty &&
      email.isEmpty &&
      phone.isEmpty &&
      age == 0 &&
      location.isEmpty;

  ProfileModel copyWith({
    int? id,
    String? name,
    String? gender,
    String? email,
    String? phone,
    int? age,
    String? location,
  }) {
    return ProfileModel(
      id: id ?? this.id,
      name: name ?? this.name,
      gender: gender ?? this.gender,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      age: age ?? this.age,
      location: location ?? this.location,
    );
  }
}