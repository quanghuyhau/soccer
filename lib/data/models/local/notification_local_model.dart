import 'package:soccer/domain/entities/notification_history_item.dart';

class NotificationLocalModel {
  const NotificationLocalModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.payloadJson,
    required this.receivedAt,
    required this.isRead,
    this.bookingId,
  });

  final String id;
  final String title;
  final String body;
  final String type;
  final String? bookingId;
  final String payloadJson;
  final DateTime receivedAt;
  final bool isRead;

  factory NotificationLocalModel.fromMap(Map<String, Object?> map) {
    return NotificationLocalModel(
      id: map['id'] as String,
      title: map['title'] as String,
      body: map['body'] as String,
      type: map['type'] as String,
      bookingId: map['booking_id'] as String?,
      payloadJson: map['payload_json'] as String,
      receivedAt: DateTime.parse(map['received_at'] as String),
      isRead: (map['is_read'] as int) == 1,
    );
  }

  factory NotificationLocalModel.fromEntity(NotificationHistoryItem entity) {
    return NotificationLocalModel(
      id: entity.id,
      title: entity.title,
      body: entity.body,
      type: entity.type,
      bookingId: entity.bookingId,
      payloadJson: entity.payloadJson,
      receivedAt: entity.receivedAt,
      isRead: entity.isRead,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'type': type,
      'booking_id': bookingId,
      'payload_json': payloadJson,
      'received_at': receivedAt.toIso8601String(),
      'is_read': isRead ? 1 : 0,
    };
  }

  NotificationHistoryItem toEntity() {
    return NotificationHistoryItem(
      id: id,
      title: title,
      body: body,
      type: type,
      bookingId: bookingId,
      payloadJson: payloadJson,
      receivedAt: receivedAt,
      isRead: isRead,
    );
  }
}
