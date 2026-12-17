import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../../auth/data/models/user_model.dart';
import '../models/student_models.dart';

class StudentRepository {
  StudentRepository({ApiClient? apiClient})
      : _api = apiClient ?? ApiClient.instance;

  final ApiClient _api;

  Future<StudentDashboardData> getDashboard() async {
    final data = await _api.get<Map<String, dynamic>>(ApiEndpoints.studentDashboard);
    return StudentDashboardData.fromJson(data);
  }

  Future<List<SemesterResultGroup>> getResults() async {
    final raw = await _api.get<dynamic>(ApiEndpoints.studentResults);
    if (raw is Map<String, dynamic>) {
      final nested = raw['semesters'] ?? raw['terms'] ?? raw['items'];
      if (nested is List) {
        return _parseSemesterOrFlatList(JsonHelpers.mapList(nested));
      }
      if (raw.containsKey('subjects') || raw.containsKey('results')) {
        return [SemesterResultGroup.fromJson(raw)];
      }
      return const [];
    }
    return _parseSemesterOrFlatList(JsonHelpers.mapList(raw));
  }

  List<SemesterResultGroup> _parseSemesterOrFlatList(
    List<Map<String, dynamic>> items,
  ) {
    if (items.isEmpty) return const [];
    final isGrouped = items.any(
      (e) =>
          e['subjects'] is List ||
          e['courses'] is List ||
          e['results'] is List ||
          e['items'] is List,
    );
    if (isGrouped) {
      return items.map(SemesterResultGroup.fromJson).toList();
    }

    // Group flat subject results by semester label/id.
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final item in items) {
      final key = JsonHelpers.str(
            item,
            ['semesterCode', 'semesterName', 'semester', 'term'],
          ) ??
          'Current';
      grouped.putIfAbsent(key, () => []).add(item);
    }
    return grouped.entries.map((entry) {
      final first = entry.value.first;
      return SemesterResultGroup.fromJson({
        'semesterId': JsonHelpers.str(first, ['semesterId']) ?? entry.key,
        'semesterCode': entry.key,
        'semesterName':
            JsonHelpers.str(first, ['semesterName']) ?? entry.key,
        'isPublished': JsonHelpers.flag(first, ['isPublished', 'published']) ?? true,
        'publishedAt': JsonHelpers.str(first, ['publishedAt']) ?? '',
        'semesterGpa': JsonHelpers.numDouble(first, ['semesterGpa']),
        'subjects': entry.value,
      });
    }).toList();
  }

  Future<List<Map<String, dynamic>>> getCourses({String? semesterId}) async {
    final raw = await _api.get<dynamic>(
      ApiEndpoints.studentCourses,
      queryParameters: semesterId != null ? {'semesterId': semesterId} : null,
    );
    return JsonHelpers.mapList(raw);
  }

  Future<Map<String, dynamic>> getCourseDetail(String classSectionId) async {
    final raw = await _api.get<Map<String, dynamic>>(
      ApiEndpoints.studentCourseDetail(classSectionId),
    );
    return raw;
  }

  Future<List<GpaHistoryPoint>> getGpaHistory() async {
    final raw = await _api.get<dynamic>(ApiEndpoints.studentGpaHistory);
    return JsonHelpers.mapList(raw).map(GpaHistoryPoint.fromJson).toList();
  }

  Future<List<StudentExam>> getExams() async {
    final raw = await _api.get<dynamic>(ApiEndpoints.studentExams);
    return JsonHelpers.mapList(raw).map(StudentExam.fromJson).toList();
  }

  Future<List<int>> downloadTranscriptPdf() async {
    final bytes = await _api.get<List<int>>(
      ApiEndpoints.studentTranscriptPdf,
      options: Options(responseType: ResponseType.bytes),
    );
    return bytes;
  }

  Future<List<AnnouncementItem>> getAnnouncementsFeed({int limit = 20}) async {
    final raw = await _api.get<dynamic>(
      ApiEndpoints.announcementsFeed,
      queryParameters: {'limit': limit},
    );
    return JsonHelpers.mapList(raw).map(AnnouncementItem.fromJson).toList();
  }

  Future<UserModel> getProfile() async {
    final data = await _api.get<Map<String, dynamic>>(ApiEndpoints.me);
    return UserModel.fromJson(data);
  }

  Future<UserModel> updateProfile({
    String? phone,
    String? address,
    String? guardianName,
    String? guardianPhone,
  }) async {
    final data = await _api.put<Map<String, dynamic>>(
      ApiEndpoints.me,
      data: {
        'phone': ?phone,
        'address': ?address,
        'guardianName': ?guardianName,
        'guardianPhone': ?guardianPhone,
      },
    );
    return UserModel.fromJson(data);
  }

  Future<List<AppNotification>> getNotifications({
    String? category,
    bool? unreadOnly,
    int page = 0,
    int size = 30,
  }) async {
    final raw = await _api.get<dynamic>(
      ApiEndpoints.notifications,
      queryParameters: {
        'page': page,
        'size': size,
        if (category != null && category.isNotEmpty) 'category': category,
        'unreadOnly': ?unreadOnly,
      },
    );
    return JsonHelpers.mapList(raw).map(AppNotification.fromJson).toList();
  }

  Future<int> getUnreadCount() async {
    final raw = await _api.get<dynamic>(ApiEndpoints.notificationsUnreadCount);
    return parseUnreadCount(raw);
  }

  /// The backend returns `{"unread": 11}`; also accept a bare number and
  /// the other common shapes, optionally wrapped in `data`.
  static int parseUnreadCount(dynamic raw) {
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? 0;
    final map = JsonHelpers.asMap(raw);
    const keys = ['unread', 'unreadCount', 'count', 'total'];
    final direct = JsonHelpers.numInt(map, keys);
    if (direct != null) return direct;
    final data = map['data'];
    if (data is num) return data.toInt();
    return JsonHelpers.numInt(JsonHelpers.asMap(data), keys) ?? 0;
  }

  Future<void> markNotificationRead(String id) async {
    await _api.post<dynamic>(ApiEndpoints.notificationRead(id));
  }

  Future<void> markAllNotificationsRead() async {
    await _api.post<dynamic>(ApiEndpoints.notificationsReadAll);
  }

  Future<void> deleteNotification(String id) async {
    await _api.delete(ApiEndpoints.notificationDelete(id));
  }

  Future<List<NotificationPreferenceItem>> getNotificationPreferences() async {
    final raw = await _api.get<dynamic>(ApiEndpoints.notificationPreferences);
    return JsonHelpers.mapList(raw)
        .map(NotificationPreferenceItem.fromJson)
        .toList();
  }

  Future<List<NotificationPreferenceItem>> updateNotificationPreferences(
    List<NotificationPreferenceItem> preferences,
  ) async {
    final raw = await _api.put<dynamic>(
      ApiEndpoints.notificationPreferences,
      data: preferences.map((e) => e.toJson()).toList(),
    );
    return JsonHelpers.mapList(raw)
        .map(NotificationPreferenceItem.fromJson)
        .toList();
  }

  Future<({String? sessionId, AiChatMessage reply})> chatWithAi({
    String? sessionId,
    required String intent,
    required String message,
  }) async {
    final data = await _api.post<Map<String, dynamic>>(
      ApiEndpoints.aiChat,
      data: {
        'sessionId': sessionId,
        'intent': intent,
        'message': message,
      },
    );
    final returnedSessionId =
        JsonHelpers.str(data, ['sessionId']) ?? sessionId;
    final reply = AiChatMessage(
      id: JsonHelpers.str(data, ['messageId', 'id']) ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      isUser: false,
      content: JsonHelpers.str(data, ['reply', 'message', 'answer', 'content']) ??
          'Here is what I found in your academic record.',
      tip: JsonHelpers.str(data, ['tip', 'warning']),
      highlights: (data['highlights'] is List)
          ? (data['highlights'] as List).map((e) => e.toString()).toList()
          : const [],
    );
    return (sessionId: returnedSessionId, reply: reply);
  }

  Future<List<AiChatSessionItem>> getAiChatSessions() async {
    final raw = await _api.get<dynamic>(ApiEndpoints.aiChatSessions);
    return JsonHelpers.mapList(raw).map(AiChatSessionItem.fromJson).toList();
  }

  Future<List<AiChatMessage>> getAiSessionMessages(String sessionId) async {
    final raw = await _api.get<dynamic>(
      ApiEndpoints.aiChatSessionMessages(sessionId),
    );
    return JsonHelpers.mapList(raw).map(AiChatMessage.fromJson).toList();
  }

  Future<AiGpaPrediction> getMyGpaPrediction() async {
    final data = await _api.post<Map<String, dynamic>>(
      ApiEndpoints.aiMyGpaPrediction,
    );
    return AiGpaPrediction.fromJson(data);
  }

  Future<AiStudyRecommendation> getMyRecommendations() async {
    final data = await _api.post<Map<String, dynamic>>(
      ApiEndpoints.aiMyRecommendations,
    );
    return AiStudyRecommendation.fromJson(data);
  }
}
