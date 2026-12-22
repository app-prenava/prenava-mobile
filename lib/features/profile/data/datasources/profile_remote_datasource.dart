import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../../core/utils/cross_platform_upload.dart';
import '../models/profile_model.dart';

class ProfileRemoteDatasource {
  final Dio _dio;

  ProfileRemoteDatasource(this._dio);

  Future<ProfileModel?> getProfile() async {
    try {
      final response = await _dio.get('/profile');

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        if (data.containsKey('profile') && data['profile'] != null) {
          return ProfileModel.fromJson(data['profile'] as Map<String, dynamic>);
        }
        return ProfileModel.fromJson(data);
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  Future<MultipartFile> _buildPhotoMultipart({
    String? photoPath,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    if (photoBytes != null && photoBytes.isNotEmpty) {
      var name = (photoName ?? '').trim();
      if (name.isEmpty && photoPath != null) {
        name = photoPath.split('/').last.split('?').first;
      }
      if (name.isEmpty) name = 'profile_photo.jpg';
      if (!name.contains('.')) name = '$name.jpg';
      return MultipartFile.fromBytes(photoBytes, filename: name);
    }
    return createMultipartFileFromPath(photoPath!, filename: photoName);
  }

  Future<ProfileModel> createProfile(
    Map<String, dynamic> data, {
    String? photoPath,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    try {
      final hasPhoto = (photoBytes != null && photoBytes.isNotEmpty) ||
          (photoPath != null && photoPath.isNotEmpty);
      dynamic requestData;

      if (hasPhoto) {
        final formFields = <String, dynamic>{};
        data.forEach((key, value) {
          if (value != null) {
            formFields[key] = value.toString();
          }
        });

        requestData = FormData.fromMap({
          ...formFields,
          'photo': await _buildPhotoMultipart(
            photoPath: photoPath,
            photoBytes: photoBytes,
            photoName: photoName,
          ),
        });
      } else {
        requestData = data;
      }

      final response = await _dio.post(
        '/profile/create',
        data: requestData,
        options: hasPhoto ? null : Options(contentType: 'application/json'),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final responseData = response.data as Map<String, dynamic>;
        if (responseData['profile'] is Map<String, dynamic>) {
          return ProfileModel.fromJson(responseData['profile'] as Map<String, dynamic>);
        }
        if (responseData['data'] is Map<String, dynamic>) {
          return ProfileModel.fromJson(responseData['data'] as Map<String, dynamic>);
        }
        final refreshed = await getProfile();
        if (refreshed != null) return refreshed;
        return ProfileModel.fromJson(responseData);
      }

      throw Exception('Failed to create profile');
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        throw Exception('Profil sudah ada. Gunakan update.');
      }
      final message = e.response?.data['message'] as String?;
      throw Exception(message ?? 'Gagal membuat profil');
    }
  }

  Future<ProfileModel> updateProfile(
    Map<String, dynamic> data, {
    String? photoPath,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    try {
      final hasPhoto = (photoBytes != null && photoBytes.isNotEmpty) ||
          (photoPath != null && photoPath.isNotEmpty);
      dynamic requestData;

      if (hasPhoto) {
        final formFields = <String, dynamic>{};
        data.forEach((key, value) {
          if (value != null) {
            formFields[key] = value.toString();
          }
        });

        requestData = FormData.fromMap({
          ...formFields,
          'photo': await _buildPhotoMultipart(
            photoPath: photoPath,
            photoBytes: photoBytes,
            photoName: photoName,
          ),
        });
      } else {
        requestData = data;
      }

      final response = await _dio.post(
        '/profile/update',
        data: requestData,
        options: hasPhoto ? null : Options(contentType: 'application/json'),
      );

      if (response.statusCode == 200) {
        final responseData = response.data as Map<String, dynamic>;
        if (responseData['profile'] is Map<String, dynamic>) {
          return ProfileModel.fromJson(responseData['profile'] as Map<String, dynamic>);
        }
        if (responseData['data'] is Map<String, dynamic>) {
          return ProfileModel.fromJson(responseData['data'] as Map<String, dynamic>);
        }
        final refreshed = await getProfile();
        if (refreshed != null) return refreshed;
        return ProfileModel.fromJson(responseData);
      }

      throw Exception('Failed to update profile');
    } on DioException catch (e) {
      final message = e.response?.data['message'] as String?;
      throw Exception(message ?? 'Gagal mengupdate profil');
    }
  }

  Future<void> deletePhoto() async {
    try {
      await _dio.delete('/profile/photo');
    } on DioException catch (e) {
      final message = e.response?.data['message'] as String?;
      throw Exception(message ?? 'Gagal menghapus foto');
    }
  }
}

