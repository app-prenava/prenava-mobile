import 'package:dio/dio.dart';
import '../models/user_model.dart';

class LoginResponse {
  final String token;
  final UserModel user;

  LoginResponse({required this.token, required this.user});

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      token: json['authorization']['token'] as String,
      user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}

/// Thrown when login is blocked because the user's email is not yet verified.
class RequiresVerificationException implements Exception {
  final String email;
  final String message;

  RequiresVerificationException({required this.email, required this.message});

  @override
  String toString() => message;
}

class AuthRemoteDatasource {
  final Dio _dio;

  AuthRemoteDatasource(this._dio);

  Future<LoginResponse> login(String email, String password) async {
    try {
      final response = await _dio.post(
        '/auth/login',
        data: {
          'email': email,
          'password': password,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        return LoginResponse.fromJson(response.data as Map<String, dynamic>);
      }

      throw Exception('Login failed');
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      final data = e.response?.data;

      if (statusCode == 403) {
        if (data is Map && data['requires_verification'] == true) {
          throw RequiresVerificationException(
            email: email,
            message: data['message'] as String? ?? 'Email belum diverifikasi.',
          );
        }
        final message = data is Map ? data['message'] as String? : null;
        throw Exception(
          message ?? 'Email belum diverifikasi. Silakan cek email untuk kode OTP.',
        );
      }

      if (statusCode == 400) {
        throw Exception(
          data is Map ? data['message'] ?? 'Login gagal' : 'Login gagal',
        );
      }

      if (statusCode == 401) {
        throw Exception('Email atau password salah');
      }

      throw Exception('Terjadi kesalahan. Silakan coba lagi.');
    }
  }

  Future<UserModel> getCurrentUser(String token) async {
    try {
      final response = await _dio.get(
        '/auth/me',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        return UserModel.fromJson(response.data as Map<String, dynamic>);
      }

      throw Exception('Failed to get user data');
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception('401 Unauthorized');
      }
      throw Exception('Network error: ${e.message}');
    }
  }

  Future<bool> validateToken(String token) async {
    try {
      final response = await _dio.get(
        '/auth/me',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<void> logout(String token) async {
    try {
      await _dio.post(
        '/auth/logout',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
    } catch (_) {
      // Ignore logout errors
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      final response = await _dio.post(
        '/auth/register',
        data: {
          'name': name,
          'email': email,
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return; // Success — user must verify email
      }

      throw Exception('Registrasi gagal');
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      final data = e.response?.data;

      if (statusCode == 422) {
        String? message;
        if (data is Map) {
          if (data['message'] is String) {
            message = data['message'] as String;
          } else if (data['errors'] is Map) {
            final errors = data['errors'] as Map<String, dynamic>;
            final firstError = errors.values.first;
            if (firstError is List && firstError.isNotEmpty) {
              message = firstError.first as String;
            }
          }
        }
        throw Exception(message ?? 'Data tidak valid. Mohon periksa kembali.');
      }

      // Handle 409 (email already exists)
      if (statusCode == 409) {
        String? message;
        if (data is Map && data['message'] is String) {
          message = data['message'] as String;
        }
        throw Exception(message ?? 'Email sudah terdaftar.');
      }

      // Handle other errors
      String? message;
      if (data is Map && data['message'] is String) {
        message = data['message'] as String;
      }
      throw Exception(message ?? 'Gagal mendaftar. Silakan coba lagi.');
    }
  }

  /// Verify email OTP after registration. Returns JWT token on success.
  Future<LoginResponse> verifyEmail(String email, String otp) async {
    try {
      final response = await _dio.post(
        '/auth/verify-email',
        data: {'email': email, 'otp': otp},
      );

      if (response.statusCode == 200 && response.data != null) {
        return LoginResponse.fromJson(response.data as Map<String, dynamic>);
      }

      throw Exception(
        response.data?['message'] ?? 'Gagal memverifikasi email',
      );
    } on DioException catch (e) {
      final message = e.response?.data?['message'];
      throw Exception(message ?? 'OTP tidak valid atau sudah kedaluwarsa.');
    }
  }

  /// Resend email verification OTP.
  Future<String> resendVerification(String email) async {
    try {
      final response = await _dio.post(
        '/auth/resend-verification',
        data: {'email': email},
      );
      if (response.statusCode != 200) {
        throw Exception(
          response.data?['message'] ?? 'Gagal mengirim ulang OTP',
        );
      }
      return response.data?['message'] ?? 'OTP verifikasi telah dikirim ulang.';
    } on DioException catch (e) {
      final message = e.response?.data?['message'];
      throw Exception(
        message ?? 'Gagal mengirim ulang OTP. Silakan coba lagi.',
      );
    }
  }

  Future<String> sendOtp(String email) async {
    try {
      final response = await _dio.post(
        '/auth/forgot-password/send-otp',
        data: {'email': email},
      );
      if (response.statusCode != 200) {
        throw Exception(response.data?['message'] ?? 'Gagal mengirim OTP');
      }
      return response.data?['message'] ?? 'Kode OTP telah dikirim';
    } on DioException catch (e) {
      final message = e.response?.data?['message'];
      throw Exception(message ?? 'Gagal mengirim email OTP. Pastikan email terdaftar.');
    }
  }

  Future<String> verifyOtp(String email, String otp) async {
    try {
      final response = await _dio.post(
        '/auth/forgot-password/verify-otp',
        data: {'email': email, 'otp': otp},
      );
      if (response.statusCode == 200 && response.data?['reset_token'] != null) {
        return response.data['reset_token'] as String;
      }
      throw Exception(response.data?['message'] ?? 'Gagal memverifikasi OTP');
    } on DioException catch (e) {
      final message = e.response?.data?['message'];
      throw Exception(message ?? 'OTP tidak valid atau sudah kedaluwarsa.');
    }
  }

  Future<void> resetPassword(String email, String resetToken, String password) async {
    try {
      final response = await _dio.post(
        '/auth/forgot-password/reset',
        data: {
          'email': email,
          'reset_token': resetToken,
          'password': password,
          'password_confirmation': password,
        },
      );
      if (response.statusCode != 200) {
        throw Exception(response.data?['message'] ?? 'Gagal mereset password');
      }
    } on DioException catch (e) {
      final message = e.response?.data?['message'];
      throw Exception(message ?? 'Gagal mereset password. Token tidak valid.');
    }
  }

  Future<LoginResponse> loginWithGoogle(String idToken) async {
    try {
      final response = await _dio.post(
        '/auth/google',
        data: {'id_token': idToken},
      );

      if (response.statusCode == 200 && response.data != null) {
        return LoginResponse.fromJson(response.data as Map<String, dynamic>);
      }

      throw Exception('Google login failed');
    } on DioException catch (e) {
      final message = e.response?.data?['message'];
      throw Exception(message ?? 'Gagal masuk dengan Google: ${e.message}');
    }
  }

  Future<UserModel> linkGoogle(String idToken) async {
    try {
      final response = await _dio.post(
        '/auth/link-google',
        data: {'id_token': idToken},
      );

      if (response.statusCode == 200 && response.data != null) {
        return UserModel.fromJson(response.data['user'] as Map<String, dynamic>);
      }

      throw Exception('Gagal menautkan akun Google');
    } on DioException catch (e) {
      final message = e.response?.data?['message'];
      throw Exception(message ?? 'Gagal menautkan akun Google: ${e.message}');
    }
  }

  Future<UserModel> simulateGoogleLink() async {
    try {
      final response = await _dio.post('/auth/simulate-google-link');

      if (response.statusCode == 200 && response.data != null) {
        return UserModel.fromJson(response.data['user'] as Map<String, dynamic>);
      }

      throw Exception('Gagal simulasi tautkan akun Google');
    } on DioException catch (e) {
      final message = e.response?.data?['message'];
      throw Exception(message ?? 'Gagal simulasi verifikasi Google: ${e.message}');
    }
  }
}
