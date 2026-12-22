class User {
  final String name;
  final String avatar;
  final String phone;
  final String uid;
  final String school;
  final String platform;
  bool status;

  User({
    required this.name,
    required this.avatar,
    required this.phone,
    required this.uid,
    required this.school,
    this.platform = 'rainClassroom',
    this.status = true,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      name: json['name'] ?? '未知用户',
      avatar: json['avatar'] ?? '',
      phone: json['phone'] ?? '未知手机号',
      uid: json['uid'] ?? '0',
      school: json['school'] ?? '未知学校',
      platform: json['platform'] ?? 'rainClassroom',
      status: json['status'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'avatar': avatar,
      'phone': phone,
      'uid': uid,
      'school': school,
      'platform': platform,
      'status': status,
    };
  }

  static User get empty => User(
    name: '',
    avatar: '',
    phone: '',
    uid: '',
    school: '',
  );

  void setStatus(bool newStatus) {
    status = newStatus;
  }
}