class NotificationHistoryItem {
  const NotificationHistoryItem({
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

  NotificationHistoryItem copyWith({bool? isRead}) {
    return NotificationHistoryItem(
      id: id,
      title: title,
      body: body,
      type: type,
      bookingId: bookingId,
      payloadJson: payloadJson,
      receivedAt: receivedAt,
      isRead: isRead ?? this.isRead,
    );
  }
}
