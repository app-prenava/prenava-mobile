import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/profile_remote_datasource.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/entities/profile.dart';
import '../../domain/repositories/profile_repository.dart';

// Datasource provider
final profileRemoteDatasourceProvider = Provider<ProfileRemoteDatasource>((ref) {
  final dio = ref.watch(appDioProvider);
  return ProfileRemoteDatasource(dio);
});

// Repository provider
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final remoteDatasource = ref.watch(profileRemoteDatasourceProvider);
  return ProfileRepositoryImpl(remoteDatasource: remoteDatasource);
});

// Profile state
class ProfileState {
  final bool isLoading;
  final Profile? profile;
  final bool hasProfile;
  final String? error;
  final String? successMessage;

  const ProfileState({
    this.isLoading = false,
    this.profile,
    this.hasProfile = false,
    this.error,
    this.successMessage,
  });

  const ProfileState.initial()
      : isLoading = false,
        profile = null,
        hasProfile = false,
        error = null,
        successMessage = null;

  ProfileState copyWith({
    bool? isLoading,
    Profile? profile,
    bool? hasProfile,
    String? error,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      profile: profile ?? this.profile,
      hasProfile: hasProfile ?? this.hasProfile,
      error: clearError ? null : (error ?? this.error),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

// Profile controller
class ProfileNotifier extends Notifier<ProfileState> {
  @override
  ProfileState build() {
    // Listen to auth state changes to reload profile on login
    ref.listen(
      authNotifierProvider.select((state) => state.isAuthenticated),
      (previous, next) {
        if (next && previous != next) {
          // User just logged in, load their profile
          loadProfile();
        } else if (!next && previous != next) {
          // User just logged out, clear profile
          clearProfile();
        }
      },
    );
    
    // Schedule loadProfile to run after build completes if authenticated
    Future.microtask(() {
      final isAuthenticated = ref.read(authNotifierProvider).isAuthenticated;
      if (isAuthenticated) {
        loadProfile();
      }
    });
    
    return const ProfileState.initial();
  }

  Future<void> loadProfile() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final repository = ref.read(profileRepositoryProvider);
      final profile = await repository.getProfile();

      state = ProfileState(
        isLoading: false,
        profile: profile,
        hasProfile: profile != null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        hasProfile: false,
      );
    }
  }

  Future<bool> saveProfile(
    Map<String, dynamic> data, {
    String? photoPath,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearSuccess: true);

    try {
      final repository = ref.read(profileRepositoryProvider);
      Profile updatedProfile;

      if (state.hasProfile) {
        updatedProfile = await repository.updateProfile(
          data,
          photoPath: photoPath,
          photoBytes: photoBytes,
          photoName: photoName,
        );
      } else {
        // Try CREATE first (POST), fallback to UPDATE on 409
        try {
          updatedProfile = await repository.createProfile(
            data,
            photoPath: photoPath,
            photoBytes: photoBytes,
            photoName: photoName,
          );
        } catch (createError) {
          final errorMsg = createError.toString();

          if (errorMsg.contains('405') ||
              errorMsg.contains('409') ||
              errorMsg.contains('Method Not Allowed') ||
              errorMsg.contains('sudah ada')) {
            updatedProfile = await repository.updateProfile(
              data,
              photoPath: photoPath,
              photoBytes: photoBytes,
              photoName: photoName,
            );
          } else {
            rethrow;
          }
        }
      }

      // Refresh profile from server to guarantee latest normalized photoUrl
      final freshProfile = await repository.getProfile() ?? updatedProfile;

      state = ProfileState(
        isLoading: false,
        profile: freshProfile,
        hasProfile: true,
        successMessage: 'Profil berhasil disimpan',
      );

      return true;
    } catch (e) {
      String errorMessage = e.toString().replaceAll('Exception: ', '');
      
      // Provide user-friendly error messages
      if (errorMessage.contains('500')) {
        errorMessage = 'Terjadi kesalahan di server. Silakan hubungi administrator.';
      } else if (errorMessage.contains('405')) {
        errorMessage = 'Fitur ini belum tersedia. Backend perlu dikonfigurasi.';
      } else if (errorMessage.contains('401') || errorMessage.contains('403')) {
        errorMessage = 'Sesi Anda telah berakhir. Silakan login kembali.';
      }

      state = state.copyWith(
        isLoading: false,
        error: errorMessage,
      );
      return false;
    }
  }

  Future<void> deletePhoto() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final repository = ref.read(profileRepositoryProvider);
      await repository.deletePhoto();
      await loadProfile();
      
      state = state.copyWith(
        isLoading: false,
        successMessage: 'Foto berhasil dihapus',
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  // Clear profile state (call this on logout)
  void clearProfile() {
    state = const ProfileState.initial();
  }
}

final profileNotifierProvider = NotifierProvider<ProfileNotifier, ProfileState>(() {
  return ProfileNotifier();
});

