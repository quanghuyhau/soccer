import 'package:soccer/domain/entities/booking.dart';

class BookingLocalModel {
  const BookingLocalModel({
    required this.cacheKey,
    required this.id,
    required this.customerUsername,
    required this.customerName,
    required this.customerPhone,
    required this.pitchId,
    required this.pitchName,
    required this.venueId,
    required this.venueName,
    required this.startTime,
    required this.endTime,
    required this.totalPrice,
    required this.status,
    required this.note,
    required this.cachedAt,
  });

  final String cacheKey;
  final String id;
  final String customerUsername;
  final String customerName;
  final String customerPhone;
  final String pitchId;
  final String pitchName;
  final String venueId;
  final String venueName;
  final DateTime startTime;
  final DateTime endTime;
  final num totalPrice;
  final String status;
  final String note;
  final DateTime cachedAt;

  factory BookingLocalModel.fromEntity({
    required String cacheKey,
    required Booking booking,
  }) {
    return BookingLocalModel(
      cacheKey: cacheKey,
      id: booking.id,
      customerUsername: booking.customerUsername,
      customerName: booking.customerName,
      customerPhone: booking.customerPhone,
      pitchId: booking.pitchId,
      pitchName: booking.pitchName,
      venueId: booking.venueId,
      venueName: booking.venueName,
      startTime: booking.startTime,
      endTime: booking.endTime,
      totalPrice: booking.totalPrice,
      status: booking.status,
      note: booking.note,
      cachedAt: DateTime.now(),
    );
  }

  factory BookingLocalModel.fromMap(Map<String, Object?> map) {
    return BookingLocalModel(
      cacheKey: map['cache_key'] as String,
      id: map['booking_id'] as String,
      customerUsername: map['customer_username'] as String,
      customerName: map['customer_name'] as String,
      customerPhone: map['customer_phone'] as String,
      pitchId: map['pitch_id'] as String,
      pitchName: map['pitch_name'] as String,
      venueId: map['venue_id'] as String,
      venueName: map['venue_name'] as String,
      startTime: DateTime.parse(map['start_time'] as String),
      endTime: DateTime.parse(map['end_time'] as String),
      totalPrice: map['total_price'] as num,
      status: map['status'] as String,
      note: map['note'] as String,
      cachedAt: DateTime.parse(map['cached_at'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'cache_key': cacheKey,
      'booking_id': id,
      'customer_username': customerUsername,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'pitch_id': pitchId,
      'pitch_name': pitchName,
      'venue_id': venueId,
      'venue_name': venueName,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'total_price': totalPrice,
      'status': status,
      'note': note,
      'cached_at': cachedAt.toIso8601String(),
    };
  }

  Booking toEntity() {
    return Booking(
      id: id,
      customerUsername: customerUsername,
      customerName: customerName,
      customerPhone: customerPhone,
      pitchId: pitchId,
      pitchName: pitchName,
      venueId: venueId,
      venueName: venueName,
      startTime: startTime,
      endTime: endTime,
      totalPrice: totalPrice,
      status: status,
      note: note,
    );
  }
}
