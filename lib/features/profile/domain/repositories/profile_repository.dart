import 'dart:typed_data';
import '../entities/profile.dart';

abstract class ProfileRepository {
  Future<Profile?> getProfile();
  Future<Profile> createProfile(
    Map<String, dynamic> data, {
    String? photoPath,
    Uint8List? photoBytes,
    String? photoName,
  });
  Future<Profile> updateProfile(
    Map<String, dynamic> data, {
    String? photoPath,
    Uint8List? photoBytes,
    String? photoName,
  });
  Future<void> deletePhoto();
}
