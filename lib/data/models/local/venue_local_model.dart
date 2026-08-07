import 'package:soccer/domain/entities/venue.dart';

class VenueLocalModel {
  const VenueLocalModel({
    required this.cacheKey,
    required this.id,
    required this.ownerId,
    required this.code,
    required this.name,
    required this.description,
    required this.phone,
    required this.address,
    required this.openTime,
    required this.closeTime,
    required this.status,
    required this.cachedAt,
  });

  final String cacheKey;
  final String id;
  final String ownerId;
  final String code;
  final String name;
  final String description;
  final String phone;
  final String address;
  final String openTime;
  final String closeTime;
  final String status;
  final DateTime cachedAt;

  factory VenueLocalModel.fromEntity({
    required String cacheKey,
    required Venue venue,
  }) {
    return VenueLocalModel(
      cacheKey: cacheKey,
      id: venue.id,
      ownerId: venue.ownerId,
      code: venue.code,
      name: venue.name,
      description: venue.description,
      phone: venue.phone,
      address: venue.address,
      openTime: venue.openTime,
      closeTime: venue.closeTime,
      status: venue.status,
      cachedAt: DateTime.now(),
    );
  }

  factory VenueLocalModel.fromMap(Map<String, Object?> map) {
    return VenueLocalModel(
      cacheKey: map['cache_key'] as String,
      id: map['venue_id'] as String,
      ownerId: map['owner_id'] as String,
      code: map['code'] as String,
      name: map['name'] as String,
      description: map['description'] as String,
      phone: map['phone'] as String,
      address: map['address'] as String,
      openTime: map['open_time'] as String,
      closeTime: map['close_time'] as String,
      status: map['status'] as String,
      cachedAt: DateTime.parse(map['cached_at'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'cache_key': cacheKey,
      'venue_id': id,
      'owner_id': ownerId,
      'code': code,
      'name': name,
      'description': description,
      'phone': phone,
      'address': address,
      'open_time': openTime,
      'close_time': closeTime,
      'status': status,
      'cached_at': cachedAt.toIso8601String(),
    };
  }

  Venue toEntity() {
    return Venue(
      id: id,
      ownerId: ownerId,
      code: code,
      name: name,
      description: description,
      phone: phone,
      address: address,
      openTime: openTime,
      closeTime: closeTime,
      status: status,
    );
  }
}
