import '../../core/firebase/firebase_service.dart';

enum ActivityType {
  productAdded,
  productUpdated,
  productDeleted,
  enquiryCreated,
  enquiryStatusChanged,
  userRegistered,
  system,
}

/// Admin audit/activity entry stored in RTDB `activities/{activityId}`.
class ActivityModel {
  final String id;
  final ActivityType type;
  final String title;
  final String description;
  final String actorId;
  final String targetId;
  final DateTime createdAt;

  const ActivityModel({
    required this.id,
    required this.type,
    required this.title,
    this.description = '',
    this.actorId = '',
    this.targetId = '',
    required this.createdAt,
  });

  factory ActivityModel.fromMap(Map<String, dynamic> rawMap, String id) {
    final map = FirebaseService.normalizeMap(rawMap);
    final rawType = map['type']?.toString() ?? 'system';
    final type = ActivityType.values.firstWhere(
      (e) => e.name == rawType,
      orElse: () => ActivityType.system,
    );

    return ActivityModel(
      id: id,
      type: type,
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      actorId: map['actorId']?.toString() ?? '',
      targetId: map['targetId']?.toString() ?? '',
      createdAt: FirebaseService.parseTimestamp(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap({bool useServerTimestamp = false}) {
    return {
      'type': type.name,
      'title': title,
      'description': description,
      'actorId': actorId,
      'targetId': targetId,
      'createdAt': useServerTimestamp
          ? FirebaseService.serverTimestamp
          : createdAt.millisecondsSinceEpoch,
    };
  }
}
