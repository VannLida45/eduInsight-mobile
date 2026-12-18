import '../../../../core/utils/json_helpers.dart';

class StudentDashboardData {
  const StudentDashboardData({
    required this.studentName,
    required this.studentCode,
    required this.major,
    required this.faculty,
    required this.department,
    required this.yearLevel,
    required this.classGroup,
    required this.cgpa,
    required this.gpaDelta,
    required this.semesterGpa,
    required this.creditsCompleted,
    required this.creditsRequired,
    required this.averageScore,
    required this.aiRecommendationSummary,
    required this.upcomingExams,
    required this.recentAnnouncements,
  });

  final String studentName;
  final String studentCode;
  final String major;
  final String faculty;
  final String department;
  final String yearLevel;
  final String classGroup;
  final double cgpa;
  final double gpaDelta;
  final double semesterGpa;
  final int creditsCompleted;
  final int creditsRequired;
  final double averageScore;
  final String aiRecommendationSummary;
  final List<StudentExam> upcomingExams;
  final List<AnnouncementItem> recentAnnouncements;

  double get graduationProgress =>
      creditsRequired > 0 ? (creditsCompleted / creditsRequired).clamp(0.0, 1.0) : 0;

  int get graduationPercent => (graduationProgress * 100).round();

  int get remainingCredits =>
      (creditsRequired - creditsCompleted).clamp(0, creditsRequired);

  factory StudentDashboardData.fromJson(Map<String, dynamic> json) {
    final data = JsonHelpers.asMap(json['data']);
    final root = data.isNotEmpty ? data : json;
    final student = JsonHelpers.asMap(root['student']);
    final summary = JsonHelpers.asMap(root['summary']);
    final gpa = JsonHelpers.asMap(root['gpa']);
    final credits = JsonHelpers.asMap(root['credits']);
    final merged = <String, dynamic>{
      ...summary,
      ...gpa,
      ...credits,
      ...student,
      ...root,
    };

    final examsRaw = JsonHelpers.mapList(
      root['upcomingExams'] ?? root['exams'],
    );
    final announcementsRaw = JsonHelpers.mapList(
      root['recentAnnouncements'] ?? root['announcements'],
    );

    final recMap = JsonHelpers.asMap(root['aiRecommendation']);
    final recSummary = JsonHelpers.str(recMap, ['summary', 'message', 'advice', 'text']) ??
        JsonHelpers.str(merged, [
          'aiRecommendationSummary',
          'recommendationSummary',
          'aiInsight',
        ]) ??
        '';

    return StudentDashboardData(
      studentName: JsonHelpers.str(
            merged,
            ['fullName', 'studentName', 'name', 'displayName'],
          ) ??
          'Student',
      studentCode: JsonHelpers.str(merged, ['studentCode', 'code']) ?? '',
      major: JsonHelpers.str(merged, ['majorName', 'major', 'program']) ?? '',
      faculty: JsonHelpers.str(merged, ['facultyName', 'faculty']) ?? '',
      department: JsonHelpers.str(merged, ['departmentName', 'department']) ?? '',
      yearLevel: JsonHelpers.str(merged, ['yearLevelName', 'yearLevel']) ?? '',
      classGroup: JsonHelpers.str(merged, ['className', 'classGroup', 'section']) ?? '',
      cgpa: JsonHelpers.numDouble(
            merged,
            ['cgpa', 'cumulativeGpa', 'overallGpa', 'currentCgpa', 'cumulativeGPA'],
          ) ??
          0.0,
      gpaDelta: JsonHelpers.numDouble(
            merged,
            ['gpaDelta', 'delta', 'gpaChange', 'trendDelta'],
          ) ??
          0.0,
      semesterGpa: JsonHelpers.numDouble(
            merged,
            ['semesterGpa', 'currentGpa', 'termGpa', 'latestSemesterGpa'],
          ) ??
          0.0,
      creditsCompleted: JsonHelpers.numInt(
            merged,
            ['creditsCompleted', 'completedCredits', 'creditsDone', 'earnedCredits'],
          ) ??
          0,
      creditsRequired: JsonHelpers.numInt(
            merged,
            ['creditsRequired', 'requiredCredits', 'totalCredits', 'graduationCredits'],
          ) ??
          136,
      averageScore: JsonHelpers.numDouble(
            merged,
            ['averageScore', 'average', 'avgScore', 'overallAverage'],
          ) ??
          0.0,
      aiRecommendationSummary: recSummary,
      upcomingExams: examsRaw.map(StudentExam.fromJson).toList(),
      recentAnnouncements: announcementsRaw.map(AnnouncementItem.fromJson).toList(),
    );
  }
}

class SemesterResultGroup {
  const SemesterResultGroup({
    required this.semesterId,
    required this.label,
    required this.fullTitle,
    required this.isPublished,
    required this.publishedAt,
    required this.semesterGpa,
    required this.credits,
    required this.averageScore,
    required this.subjects,
    this.scoresEntered = true,
    this.verificationInProgress = true,
  });

  final String semesterId;
  final String label;
  final String fullTitle;
  final bool isPublished;
  final String publishedAt;
  final double semesterGpa;
  final int credits;
  final double averageScore;
  final List<SubjectResultItem> subjects;
  final bool scoresEntered;
  final bool verificationInProgress;

  factory SemesterResultGroup.fromJson(Map<String, dynamic> json) {
    final subjectsRaw = JsonHelpers.mapList(
      json['subjects'] ?? json['courses'] ?? json['items'] ?? json['results'],
    );
    final subjects = subjectsRaw.map(SubjectResultItem.fromJson).toList();
    final publishedFlag = JsonHelpers.flag(json, ['isPublished', 'published']);
    final status = (JsonHelpers.str(json, ['status']) ?? '').toUpperCase();
    final isPublished = publishedFlag ??
        (status == 'PUBLISHED' || (status.isEmpty && subjects.isNotEmpty));

    final label = JsonHelpers.str(json, ['shortLabel', 'code', 'semesterCode', 'label']) ??
        JsonHelpers.str(json, ['semesterName', 'name']) ??
        'Semester';

    final computedCredits = subjects.fold<int>(0, (sum, s) => sum + s.credits);
    final computedAvg = subjects.isNotEmpty
        ? subjects.fold<double>(0, (sum, s) => sum + s.score) / subjects.length
        : 0.0;

    return SemesterResultGroup(
      semesterId: JsonHelpers.str(json, ['semesterId', 'id']) ?? label,
      label: label,
      fullTitle: JsonHelpers.str(json, ['semesterName', 'fullName', 'title']) ?? label,
      isPublished: isPublished,
      publishedAt: JsonHelpers.str(json, ['publishedAt', 'publishedDate']) ?? '',
      semesterGpa: JsonHelpers.numDouble(json, ['semesterGpa', 'gpa', 'termGpa']) ?? 0.0,
      credits: JsonHelpers.numInt(json, ['credits', 'totalCredits']) ?? computedCredits,
      averageScore:
          JsonHelpers.numDouble(json, ['averageScore', 'average', 'avgScore']) ??
              computedAvg,
      subjects: subjects,
      scoresEntered: JsonHelpers.flag(json, ['scoresEntered']) ?? true,
      verificationInProgress:
          JsonHelpers.flag(json, ['verificationInProgress']) ?? !isPublished,
    );
  }
}

class SubjectResultItem {
  const SubjectResultItem({
    required this.classSectionId,
    required this.subjectName,
    required this.subjectCode,
    required this.credits,
    required this.score,
    required this.gpa,
    required this.letterGrade,
    this.classAverage,
    this.professorName = '',
  });

  final String classSectionId;
  final String subjectName;
  final String subjectCode;
  final int credits;
  final double score;
  final double gpa;
  final String letterGrade;
  final double? classAverage;
  final String professorName;

  factory SubjectResultItem.fromJson(Map<String, dynamic> json) {
    final subject = JsonHelpers.asMap(json['subject']);
    final merged = <String, dynamic>{...subject, ...json};
    final score =
        JsonHelpers.numDouble(merged, ['totalScore', 'score', 'finalScore', 'marks']) ??
            0.0;
    return SubjectResultItem(
      classSectionId:
          JsonHelpers.str(merged, ['classSectionId', 'sectionId', 'id']) ?? '',
      subjectName:
          JsonHelpers.str(merged, ['subjectName', 'courseName', 'name', 'title']) ??
              'Subject',
      subjectCode: JsonHelpers.str(merged, ['subjectCode', 'courseCode', 'code']) ?? '',
      credits: JsonHelpers.numInt(merged, ['credits', 'creditHours']) ?? 3,
      score: score,
      gpa: JsonHelpers.numDouble(merged, ['gpa', 'gradePoint', 'point']) ??
          _estimateGpa(score),
      letterGrade:
          JsonHelpers.str(merged, ['letterGrade', 'grade']) ?? _estimateGrade(score),
      classAverage:
          JsonHelpers.numDouble(merged, ['classAverage', 'classAvg', 'avgScore']),
      professorName: JsonHelpers.str(merged, ['professorName', 'instructor']) ?? '',
    );
  }

  static String _estimateGrade(double score) {
    if (score >= 85) return 'A';
    if (score >= 80) return 'B+';
    if (score >= 70) return 'B';
    if (score >= 65) return 'C+';
    if (score >= 50) return 'C';
    if (score >= 45) return 'D';
    return 'F';
  }

  static double _estimateGpa(double score) {
    if (score >= 85) return 4.0;
    if (score >= 80) return 3.5;
    if (score >= 70) return 3.0;
    if (score >= 65) return 2.5;
    if (score >= 50) return 2.0;
    if (score >= 45) return 1.5;
    return 0.0;
  }
}

class GpaHistoryPoint {
  const GpaHistoryPoint({
    required this.label,
    required this.fullTitle,
    required this.gpa,
    required this.credits,
    this.averageScore,
  });

  final String label;
  final String fullTitle;
  final double gpa;
  final int credits;
  final double? averageScore;

  factory GpaHistoryPoint.fromJson(Map<String, dynamic> json) {
    final label =
        JsonHelpers.str(json, ['shortLabel', 'semesterCode', 'code', 'label']) ??
            JsonHelpers.str(json, ['semesterName', 'name']) ??
            'Term';
    return GpaHistoryPoint(
      label: label,
      fullTitle: JsonHelpers.str(json, ['semesterName', 'fullTitle', 'title']) ?? label,
      gpa: JsonHelpers.numDouble(json, ['semesterGpa', 'gpa', 'value']) ?? 0.0,
      credits: JsonHelpers.numInt(json, ['credits', 'earnedCredits']) ?? 0,
      averageScore: JsonHelpers.numDouble(json, ['averageScore', 'average']),
    );
  }
}

class StudentExam {
  const StudentExam({
    required this.id,
    required this.subjectName,
    required this.subjectCode,
    required this.examDate,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.seat,
    required this.examType,
  });

  final String id;
  final String subjectName;
  final String subjectCode;
  final DateTime? examDate;
  final String startTime;
  final String endTime;
  final String room;
  final String seat;
  final String examType;

  String get timeRange {
    if (startTime.isNotEmpty && endTime.isNotEmpty) return '$startTime – $endTime';
    return startTime.isNotEmpty ? startTime : 'TBA';
  }

  int? get daysRemaining {
    if (examDate == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(examDate!.year, examDate!.month, examDate!.day);
    return target.difference(today).inDays;
  }

  bool get isUpcoming {
    final days = daysRemaining;
    return days == null || days >= 0;
  }

  factory StudentExam.fromJson(Map<String, dynamic> json) {
    final dateStr =
        JsonHelpers.str(json, ['examDate', 'date', 'scheduledDate', 'startsAt']);
    return StudentExam(
      id: JsonHelpers.str(json, ['id', 'examId']) ?? '',
      subjectName:
          JsonHelpers.str(json, ['subjectName', 'courseName', 'title', 'name']) ??
              'Exam',
      subjectCode: JsonHelpers.str(json, ['subjectCode', 'courseCode', 'code']) ?? '',
      examDate: dateStr != null ? DateTime.tryParse(dateStr) : null,
      startTime: _trimTime(JsonHelpers.str(json, ['startTime', 'fromTime']) ?? ''),
      endTime: _trimTime(JsonHelpers.str(json, ['endTime', 'toTime']) ?? ''),
      room: JsonHelpers.str(json, ['room', 'roomName', 'location', 'hall']) ?? 'TBA',
      seat: JsonHelpers.str(json, ['seatNumber', 'seat']) ?? '',
      examType: JsonHelpers.str(json, ['examType', 'type']) ?? 'Final',
    );
  }

  static String _trimTime(String raw) {
    if (raw.length >= 5 && raw.contains(':')) {
      return raw.substring(0, 5);
    }
    return raw;
  }
}

class AnnouncementItem {
  const AnnouncementItem({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.author,
    required this.publishedAt,
    required this.isImportant,
    required this.isUnread,
    this.periodTitle = '',
    this.periodValue = '',
    this.periodSubtitle = '',
    this.attachmentName = '',
    this.attachmentSize = '',
    this.attachmentUrl = '',
  });

  final String id;
  final String title;
  final String body;
  final String category;
  final String author;
  final DateTime? publishedAt;
  final bool isImportant;
  final bool isUnread;
  final String periodTitle;
  final String periodValue;
  final String periodSubtitle;
  final String attachmentName;
  final String attachmentSize;
  final String attachmentUrl;

  factory AnnouncementItem.fromJson(Map<String, dynamic> json) {
    final dateStr = JsonHelpers.str(
      json,
      ['publishedAt', 'createdAt', 'date', 'updatedAt'],
    );
    final priority = (JsonHelpers.str(json, ['priority']) ?? '').toUpperCase();
    return AnnouncementItem(
      id: JsonHelpers.str(json, ['id']) ?? '',
      title: JsonHelpers.str(json, ['title', 'subject']) ?? 'Announcement',
      body: JsonHelpers.str(json, ['content', 'body', 'message', 'summary']) ?? '',
      category: _normalizeCategory(
        JsonHelpers.str(json, ['category', 'type', 'tag']) ?? 'Academic',
      ),
      author:
          JsonHelpers.str(json, ['authorName', 'senderName', 'createdByName']) ??
              'Academic Office',
      publishedAt: dateStr != null ? DateTime.tryParse(dateStr)?.toLocal() : null,
      isImportant: JsonHelpers.flag(json, ['isImportant', 'pinned', 'important']) ??
          (priority == 'HIGH' || priority == 'URGENT'),
      isUnread: !(JsonHelpers.flag(json, ['isRead', 'read']) ?? false),
      periodTitle: JsonHelpers.str(json, ['highlightLabel']) ?? '',
      periodValue: JsonHelpers.str(json, ['highlightValue']) ?? '',
      periodSubtitle: JsonHelpers.str(json, ['highlightSubtitle']) ?? '',
      attachmentName: JsonHelpers.str(json, ['attachmentName']) ?? '',
      attachmentSize: JsonHelpers.str(json, ['attachmentSize']) ?? '',
      attachmentUrl: JsonHelpers.str(json, ['attachmentUrl']) ?? '',
    );
  }

  static String _normalizeCategory(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('exam')) return 'Exams';
    if (lower.contains('result')) return 'Results';
    if (lower.contains('event')) return 'Events';
    if (lower.contains('system')) return 'System';
    return 'Academic';
  }
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.createdAt,
    required this.isRead,
  });

  final String id;
  final String title;
  final String body;
  final String category;
  final DateTime? createdAt;
  final bool isRead;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      category: category,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
    );
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final dateStr = JsonHelpers.str(json, ['createdAt', 'sentAt', 'timestamp']);
    return AppNotification(
      id: JsonHelpers.str(json, ['id']) ?? '',
      title: JsonHelpers.str(json, ['title', 'subject']) ?? 'Notification',
      body: JsonHelpers.str(json, ['body', 'message', 'content']) ?? '',
      category: _normalizeCategory(
        JsonHelpers.str(json, ['category', 'type']) ?? 'Academic',
      ),
      createdAt: dateStr != null ? DateTime.tryParse(dateStr)?.toLocal() : null,
      isRead: JsonHelpers.flag(json, ['isRead', 'read']) ??
          (JsonHelpers.str(json, ['readAt']) != null),
    );
  }

  static String _normalizeCategory(String raw) {
    // Match whole words (e.g. AI_RISK_ALERT -> [AI, RISK, ALERT]) so that
    // words which merely contain "AI" (MAINTENANCE, AVAILABLE, EMAIL) don't
    // land in the AI tab.
    final words = raw
        .toUpperCase()
        .split(RegExp(r'[^A-Z0-9]+'))
        .where((w) => w.isNotEmpty)
        .toSet();
    if (words.intersection(const {'AI', 'RISK', 'STUDY'}).isNotEmpty) {
      return 'AI';
    }
    if (words
        .intersection(const {'SYSTEM', 'AUTH', 'SECURITY', 'MAINTENANCE'})
        .isNotEmpty) {
      return 'System';
    }
    return 'Academic';
  }
}

class NotificationPreferenceItem {
  const NotificationPreferenceItem({
    required this.category,
    required this.push,
    required this.email,
    required this.inApp,
  });

  final String category;
  final bool push;
  final bool email;
  final bool inApp;

  NotificationPreferenceItem copyWith({
    bool? push,
    bool? email,
    bool? inApp,
  }) {
    return NotificationPreferenceItem(
      category: category,
      push: push ?? this.push,
      email: email ?? this.email,
      inApp: inApp ?? this.inApp,
    );
  }

  factory NotificationPreferenceItem.fromJson(Map<String, dynamic> json) {
    return NotificationPreferenceItem(
      category: JsonHelpers.str(json, ['category']) ?? 'GENERAL',
      push: JsonHelpers.flag(json, ['push']) ?? true,
      email: JsonHelpers.flag(json, ['email']) ?? true,
      inApp: JsonHelpers.flag(json, ['inApp']) ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'category': category,
        'push': push,
        'email': email,
        'inApp': inApp,
      };
}

class AiChatSessionItem {
  const AiChatSessionItem({
    required this.id,
    required this.title,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final DateTime? updatedAt;

  factory AiChatSessionItem.fromJson(Map<String, dynamic> json) {
    final dateStr = JsonHelpers.str(json, ['updatedAt', 'createdAt']);
    return AiChatSessionItem(
      id: JsonHelpers.str(json, ['id', 'sessionId']) ?? '',
      title: JsonHelpers.str(json, ['title', 'lastMessage', 'topic']) ??
          'Academic Assistant Chat',
      updatedAt: dateStr != null ? DateTime.tryParse(dateStr)?.toLocal() : null,
    );
  }
}

class AiChatMessage {
  const AiChatMessage({
    required this.id,
    required this.isUser,
    required this.content,
    this.tip,
    this.highlights = const [],
  });

  final String id;
  final bool isUser;
  final String content;
  final String? tip;
  final List<String> highlights;

  factory AiChatMessage.fromJson(Map<String, dynamic> json) {
    final role = (JsonHelpers.str(json, ['role', 'sender']) ?? '').toUpperCase();
    final isUser = JsonHelpers.flag(json, ['isUser']) ??
        (role == 'USER' || role == 'STUDENT');
    final bulletsRaw = json['highlights'] ?? json['bullets'];
    final bullets = bulletsRaw is List
        ? bulletsRaw.map((e) => e.toString()).toList()
        : const <String>[];
    return AiChatMessage(
      id: JsonHelpers.str(json, ['id']) ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      isUser: isUser,
      content: JsonHelpers.str(json, ['message', 'reply', 'content', 'answer', 'text']) ??
          '',
      tip: JsonHelpers.str(json, ['tip', 'warning', 'note']),
      highlights: bullets,
    );
  }
}

class AiStudyRecommendation {
  const AiStudyRecommendation({
    required this.targetGpa,
    required this.weeklyHours,
    required this.summary,
    required this.focusSubjects,
    required this.tasks,
  });

  final double targetGpa;
  final int weeklyHours;
  final String summary;
  final List<StudyFocusSubject> focusSubjects;
  final List<StudyTaskItem> tasks;

  factory AiStudyRecommendation.fromJson(Map<String, dynamic> json) {
    final subjectsRaw = JsonHelpers.mapList(
      json['focusSubjects'] ?? json['subjects'] ?? json['recommendations'],
    );
    final tasksRaw = JsonHelpers.mapList(json['tasks'] ?? json['dailyTasks']);

    final focusSubjects = subjectsRaw.map(StudyFocusSubject.fromJson).toList();
    final tasks = tasksRaw.map(StudyTaskItem.fromJson).toList();

    return AiStudyRecommendation(
      targetGpa: JsonHelpers.numDouble(json, ['targetGpa', 'predictedGpa']) ?? 3.90,
      weeklyHours: JsonHelpers.numInt(json, ['weeklyHours', 'totalHours']) ??
          focusSubjects.fold<int>(0, (s, e) => s + e.hoursPerWeek),
      summary: JsonHelpers.str(json, ['summary', 'advice', 'overview', 'message']) ??
          '',
      focusSubjects: focusSubjects,
      tasks: tasks,
    );
  }
}

class StudyFocusSubject {
  const StudyFocusSubject({
    required this.subjectName,
    required this.reason,
    required this.priority,
    required this.hoursPerWeek,
  });

  final String subjectName;
  final String reason;
  final String priority;
  final int hoursPerWeek;

  factory StudyFocusSubject.fromJson(Map<String, dynamic> json) {
    return StudyFocusSubject(
      subjectName:
          JsonHelpers.str(json, ['subjectName', 'courseName', 'title', 'subject']) ??
              'Subject',
      reason: JsonHelpers.str(json, ['reason', 'note', 'description', 'action']) ?? '',
      priority: JsonHelpers.str(json, ['priority', 'level', 'urgency']) ?? 'Medium',
      hoursPerWeek: JsonHelpers.numInt(json, ['hoursPerWeek', 'hours']) ?? 3,
    );
  }
}

class StudyTaskItem {
  const StudyTaskItem({
    required this.id,
    required this.title,
    required this.subtitle,
    this.completed = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final bool completed;

  factory StudyTaskItem.fromJson(Map<String, dynamic> json) {
    final title = JsonHelpers.str(json, ['title', 'task', 'name']) ?? 'Study task';
    return StudyTaskItem(
      id: JsonHelpers.str(json, ['id']) ?? title,
      title: title,
      subtitle: JsonHelpers.str(json, ['subtitle', 'subject', 'duration']) ?? '',
      completed: JsonHelpers.flag(json, ['completed', 'done']) ?? false,
    );
  }
}

class AiGpaPrediction {
  const AiGpaPrediction({
    required this.predictedGpa,
    required this.riskLevel,
    required this.statusText,
    required this.subtitle,
    required this.advice,
  });

  final double predictedGpa;
  final String riskLevel;
  final String statusText;
  final String subtitle;
  final String advice;

  factory AiGpaPrediction.fromJson(Map<String, dynamic> json) {
    final risk = (JsonHelpers.str(json, ['riskLevel', 'risk']) ?? 'LOW').toUpperCase();
    final isLow = risk.contains('LOW') || risk.contains('NONE') || risk.contains('ON_TRACK');
    return AiGpaPrediction(
      predictedGpa: JsonHelpers.numDouble(json, ['predictedGpa', 'nextGpa', 'gpa']) ?? 0.0,
      riskLevel: risk,
      statusText: JsonHelpers.str(json, ['statusLabel', 'status']) ??
          (isLow ? 'Academic status: On track' : 'Academic status: Needs attention'),
      subtitle: JsonHelpers.str(json, ['subtitle', 'standing', 'summary']) ??
          (isLow ? 'Low risk · Keep up your study momentum' : 'Review focus subjects in your study plan'),
      advice: JsonHelpers.str(json, ['advice', 'explanation', 'message']) ?? '',
    );
  }
}
