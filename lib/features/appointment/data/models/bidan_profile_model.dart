import '../../domain/entities/bidan_profile.dart';

class BidanProfileModel extends BidanProfile {
  BidanProfileModel({
    required super.id,
    super.locationId,
    required super.name,
    super.bidanName,
    super.tempatPraktik,
    required super.phone,
    required super.address,
    required super.latitude,
    required super.longitude,
    super.distanceKm,
    super.averageRating,
    super.totalReviews,
    super.specialization,
    super.workingHoursStart,
    super.workingHoursEnd,
    super.operatingHoursLabel,
    super.operatingHours,
    super.provinceName,
    super.regencyName,
    super.districtName,
    super.strNumber,
    super.sipNumber,
    super.isVerifiedPartner,
    super.photoUrl,
    super.notes,
    super.serviceBadge,
  });

  factory BidanProfileModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? parsedHours;
    final rawHours = json['operating_hours'];
    if (rawHours is Map<String, dynamic>) {
      parsedHours = rawHours;
    }

    return BidanProfileModel(
      id: (json['bidan_id'] as num?)?.toInt() ??
          (json['id'] as num?)?.toInt() ??
          0,
      locationId: (json['location_id'] as num?)?.toInt() ??
          (json['bidan_location_id'] as num?)?.toInt(),
      name: json['name']?.toString() ??
          json['tempat_praktik']?.toString() ??
          json['bidan_name']?.toString() ??
          '',
      bidanName: json['bidan_name']?.toString(),
      tempatPraktik: json['tempat_praktik']?.toString(),
      phone: json['phone']?.toString() ?? json['no_hp']?.toString() ?? '',
      address: json['address']?.toString() ??
          json['address_label']?.toString() ??
          json['alamat_praktik']?.toString() ??
          '',
      latitude: (json['latitude'] as num?)?.toDouble() ??
          (json['lat'] as num?)?.toDouble() ??
          0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ??
          (json['lng'] as num?)?.toDouble() ??
          0.0,
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      averageRating: (json['average_rating'] as num?)?.toDouble(),
      totalReviews: (json['total_reviews'] as num?)?.toInt(),
      specialization:
          json['specialization']?.toString() ?? json['spesialisasi']?.toString(),
      workingHoursStart: json['working_hours_start']?.toString(),
      workingHoursEnd: json['working_hours_end']?.toString(),
      operatingHoursLabel: json['operating_hours_label']?.toString(),
      operatingHours: parsedHours,
      provinceName: json['province_name']?.toString(),
      regencyName: json['regency_name']?.toString(),
      districtName: json['district_name']?.toString(),
      strNumber: json['str_number']?.toString(),
      sipNumber: json['sip_number']?.toString(),
      isVerifiedPartner: json['is_verified_partner'] == true,
      photoUrl: json['photo_url']?.toString(),
      notes: json['notes']?.toString(),
      serviceBadge: json['service_badge']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'location_id': locationId,
      'name': name,
      'bidan_name': bidanName,
      'tempat_praktik': tempatPraktik,
      'phone': phone,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'average_rating': averageRating,
      'total_reviews': totalReviews,
      'specialization': specialization,
      'working_hours_start': workingHoursStart,
      'working_hours_end': workingHoursEnd,
      'operating_hours_label': operatingHoursLabel,
      'operating_hours': operatingHours,
      'province_name': provinceName,
      'regency_name': regencyName,
      'district_name': districtName,
      'str_number': strNumber,
      'sip_number': sipNumber,
      'is_verified_partner': isVerifiedPartner,
      'photo_url': photoUrl,
      'distance_km': distanceKm,
      'notes': notes,
      'service_badge': serviceBadge,
    };
  }

  BidanProfile toEntity() => this;

  static BidanProfileModel fromEntity(BidanProfile entity) {
    return BidanProfileModel(
      id: entity.id,
      locationId: entity.locationId,
      name: entity.name,
      bidanName: entity.bidanName,
      tempatPraktik: entity.tempatPraktik,
      phone: entity.phone,
      address: entity.address,
      latitude: entity.latitude,
      longitude: entity.longitude,
      distanceKm: entity.distanceKm,
      averageRating: entity.averageRating,
      totalReviews: entity.totalReviews,
      specialization: entity.specialization,
      workingHoursStart: entity.workingHoursStart,
      workingHoursEnd: entity.workingHoursEnd,
      operatingHoursLabel: entity.operatingHoursLabel,
      operatingHours: entity.operatingHours,
      provinceName: entity.provinceName,
      regencyName: entity.regencyName,
      districtName: entity.districtName,
      strNumber: entity.strNumber,
      sipNumber: entity.sipNumber,
      isVerifiedPartner: entity.isVerifiedPartner,
      photoUrl: entity.photoUrl,
      notes: entity.notes,
      serviceBadge: entity.serviceBadge,
    );
  }
}
