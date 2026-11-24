import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/env.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../core/widgets/ios_pwa_guide_banner.dart';
import '../providers/auth_providers.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../widgets/google_web_button/google_web_button.dart';
import '../../../screening/presentation/providers/screening_providers.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _emailVerificationError;
  bool _isGoogleLoading = false;
  StreamSubscription<GoogleSignInAccount?>? _googleSignInSubscription;
  late final GoogleSignIn _googleSignIn;

  @override
  void initState() {
    super.initState();
    final isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    _googleSignIn = GoogleSignIn(
      scopes: ['email'],
      serverClientId: isAndroid ? Env.googleWebClientId : null,
      clientId: kIsWeb ? Env.googleWebClientId : null,
    );

    if (kIsWeb) {
      _googleSignInSubscription = _googleSignIn.onCurrentUserChanged.listen(
        (GoogleSignInAccount? account) {
          if (account != null && !_isGoogleLoading) {
            _processGoogleAuth(account, isSilent: false);
          }
        },
        onError: (err) {
          debugPrint('[GOOGLE WEB] onCurrentUserChanged error: $err');
        },
      );
      _googleSignIn.signInSilently();
    }
  }

  @override
  void dispose() {
    _googleSignInSubscription?.cancel();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final success = await ref.read(authNotifierProvider.notifier).login(
          email,
          password,
        );

    if (!mounted) return;

    if (success) {
      await ref.read(profileNotifierProvider.notifier).loadProfile();
      final profileState = ref.read(profileNotifierProvider);

      if (!mounted) return;

      if (profileState.hasProfile) {
        final screeningResult =
            await ref.read(screeningNotifierProvider.notifier).loadLatest();
        if (!mounted) return;
        if (screeningResult != null && !screeningResult.hasCompletedScreening) {
          context.go('/screening', extra: {'isInitial': true});
        } else {
          context.go('/home');
        }
      } else {
        context.go('/profile-onboarding');
      }
    } else {
      final authState = ref.read(authNotifierProvider);

      // Backend returned requires_verification: true
      if (authState.pendingVerificationEmail != null) {
        context.go('/email-verification',
            extra: authState.pendingVerificationEmail);
        return;
      }

      final error = authState.error ?? 'Login gagal';

      // Jika error mengandung pesan verifikasi email (dari response 403),
      // tampilkan sebagai inline error di bawah field email.
      if (error.contains('belum diverifikasi')) {
        setState(() {
          _emailVerificationError = error;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _processGoogleAuth(
    GoogleSignInAccount googleUser, {
    bool isSilent = false,
  }) async {
    if (!mounted) return;
    setState(() => _isGoogleLoading = true);
    try {
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final String? idToken = googleAuth.idToken;

      debugPrint('[GOOGLE] accessToken: ${googleAuth.accessToken != null}');
      debugPrint('[GOOGLE] idToken: ${idToken != null}');

      if (idToken == null) {
        if (!mounted) return;
        if (!isSilent) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Gagal mendapatkan token autentikasi Google. Silakan coba lagi.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      if (!mounted) return;

      final success = await ref
          .read(authNotifierProvider.notifier)
          .loginWithGoogle(idToken);

      if (!mounted) return;

      if (success) {
        await ref.read(profileNotifierProvider.notifier).loadProfile();
        final profileState = ref.read(profileNotifierProvider);

        if (!mounted) return;

        if (profileState.hasProfile) {
          final screeningResult =
              await ref.read(screeningNotifierProvider.notifier).loadLatest();
          if (!mounted) return;
          if (screeningResult != null && !screeningResult.hasCompletedScreening) {
            context.go('/screening', extra: {'isInitial': true});
          } else {
            context.go('/home');
          }
        } else {
          context.go('/profile-onboarding');
        }
      } else {
        final error = ref.read(authNotifierProvider).error;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(error ?? 'Login dengan Google gagal. Silakan coba lagi.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      debugPrint('[GOOGLE] Auth error: $e');
      if (!mounted) return;
      if (!isSilent) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Terjadi kendala saat menghubungkan akun Google.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGoogleLoading = false);
      }
    }
  }

  Future<void> _handleGoogleLogin() async {
    if (_isGoogleLoading) return;
    setState(() => _isGoogleLoading = true);
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        // User cancelled account picker
        if (mounted) setState(() => _isGoogleLoading = false);
        return;
      }
      await _processGoogleAuth(googleUser, isSilent: false);
    } catch (e) {
      debugPrint('[GOOGLE] Error: $e');
      if (!mounted) return;
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('sign_in_canceled') ||
          errorStr.contains('canceled') ||
          errorStr.contains('popup_closed_by_user')) {
        return;
      }

      String friendlyMessage;
      if (errorStr.contains('network_error') ||
          errorStr.contains('socketexception') ||
          errorStr.contains('connection')) {
        friendlyMessage =
            'Koneksi internet bermasalah. Periksa jaringan Anda dan coba lagi.';
      } else if (errorStr.contains('apiexception: 10') ||
          errorStr.contains('developer_error')) {
        friendlyMessage =
            'Konfigurasi autentikasi Google belum sesuai dengan tanda tangan aplikasi.';
      } else {
        friendlyMessage =
            'Terjadi kendala saat login dengan Google. Silakan coba lagi.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyMessage),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isGoogleLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const IosPwaGuideBanner(),
              const SizedBox(height: 16),
              _buildIllustration(),
              const SizedBox(height: 32),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTitle(),
                      const SizedBox(height: 32),
                      _buildEmailField(),
                      const SizedBox(height: 20),
                      _buildPasswordField(),
                      const SizedBox(height: 16),
                      _buildForgotPassword(),
                      const SizedBox(height: 32),
                      _buildLoginButton(authState),
                      const SizedBox(height: 16),
                      _buildCustomDivider(),
                      const SizedBox(height: 16),
                      _buildGoogleLoginButton(authState),
                      const SizedBox(height: 24),
                      _buildRegisterLink(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIllustration() {
    return Center(
      child: Image.asset(
        'assets/images/login.png',
        height: 200,
        fit: BoxFit.contain,
      ),
    );
  }

  Widget _buildTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Masuk',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Color(0xFF424242),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 60,
          height: 4,
          decoration: BoxDecoration(
            color: const Color(0xFFFA6978),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }

  Widget _buildEmailField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Email',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFF424242),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          // Clear inline error setiap kali user mengubah teks di field email
          onChanged: (_) {
            if (_emailVerificationError != null) {
              setState(() => _emailVerificationError = null);
            }
          },
          decoration: InputDecoration(
            hintText: 'contoh@gmail.com',
            hintStyle: TextStyle(color: Colors.grey[400]),
            prefixIcon:
                Icon(Icons.email_outlined, color: Colors.grey[400], size: 20),
            filled: true,
            fillColor: Colors.grey[50],
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                // Border merah jika ada verification error
                color: _emailVerificationError != null
                    ? Colors.red
                    : Colors.grey[300]!,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: _emailVerificationError != null
                    ? Colors.red
                    : const Color(0xFFFA6978),
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red, width: 1.5),
            ),
            // Pesan inline merah di bawah field; null = tidak tampil
            errorText: _emailVerificationError,
            errorStyle: const TextStyle(color: Colors.red, fontSize: 13),
            errorMaxLines: 3,
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Email wajib diisi';
            }
            if (!value.contains('@')) {
              return 'Email tidak valid';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kata Sandi',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFF424242),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          decoration: InputDecoration(
            hintText: 'Masukkan sandi Anda',
            hintStyle: TextStyle(color: Colors.grey[400]),
            prefixIcon:
                Icon(Icons.lock_outline, color: Colors.grey[400], size: 20),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: Colors.grey[400],
                size: 20,
              ),
              onPressed: () {
                setState(() {
                  _obscurePassword = !_obscurePassword;
                });
              },
            ),
            filled: true,
            fillColor: Colors.grey[50],
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFFA6978), width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red),
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Password wajib diisi';
            }
            if (value.length < 6) {
              return 'Password minimal 6 karakter';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildForgotPassword() {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: () {
          context.push('/forgot-password');
        },
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(0, 0),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: const Text(
          'Lupa kata sandi?',
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFFFA6978),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildLoginButton(AuthState authState) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: authState.isLoading ? null : _handleLogin,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFA6978),
          disabledBackgroundColor:
              const Color(0xFFFA6978).withValues(alpha: 0.6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: authState.isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Text(
                'Masuk',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
      ),
    );
  }

  Widget _buildCustomDivider() {
    return Row(
      children: [
        const Expanded(
            child: Divider(color: Color(0xFFE0E0E0), thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Atau',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const Expanded(
            child: Divider(color: Color(0xFFE0E0E0), thickness: 1)),
      ],
    );
  }

  Widget _buildGoogleLoginButton(AuthState authState) {
    if (kIsWeb) {
      return buildGoogleWebButton(isSignUp: false);
    }
    final isDisabled = authState.isLoading || _isGoogleLoading;
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton(
        onPressed: isDisabled ? null : _handleGoogleLogin,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: const BorderSide(color: Color(0xFFE0E0E0), width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: _isGoogleLoading
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Color(0xFFFA6978)),
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Menghubungkan Akun Google...',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF424242),
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/google_logo.png',
                    height: 24,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Lanjutkan dengan Google',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF424242),
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildRegisterLink() {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Belum Punya Akun? ',
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[700],
            ),
          ),
          TextButton(
            onPressed: () => context.go('/register'),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Daftar',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFFFA6978),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
