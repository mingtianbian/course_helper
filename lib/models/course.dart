class Course {
  final String courseId;
  final String classId;
  final String image;
  final String name;
  final String teacher;
  final bool state;
  final String? note;
  final String? lessonId;

  Course({
    required this.courseId,
    required this.classId,
    required this.image,
    required this.name,
    required this.teacher,
    this.note,
    required this.state,
    this.lessonId,
  });

  factory Course.fromRCJson(Map<String, dynamic> json) {
    return Course(
      courseId: json['course_id']?.toString() ?? '',
      classId: json['classroom_id']?.toString() ?? '',
      image: json['teacher']?['avatar'] ?? '',
      name: json['course_name'] ?? '未知课程',
      teacher: json['teacher']?['name'] ?? '未知教师',
      note: json['classroom_name'],
      state: true,
      lessonId: json['lesson_id'],
    );
  }

  Map<String, String> toJson() => {
    'courseId': courseId,
    'classId': classId,
    'image': image,
    'name': name,
    'teacher': teacher,
    'note': note ?? '',
    'state': state.toString(),
  };
}