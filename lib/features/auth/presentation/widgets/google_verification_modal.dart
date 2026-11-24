import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../core/config/env.dart';
import '../providers/auth_providers.dart';
import 'google_web_button/google_web_button.dart';

class GoogleVerificationModal extends ConsumerStatefulWidget {
  const GoogleVerificationModal({super.key});

  static Future<bool?> show(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => const GoogleVerificationModal(),
    );
  }

  @override
  ConsumerState<GoogleVerificationModal> createState() => _GoogleVerificationModalState();
}

class _GoogleVerificationModalState extends ConsumerState<GoogleVerificationModal> {
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<GoogleSignInAccount?>? _googleSignInSubscription;
  late final GoogleSignIn _googleSignIn;

  @override
  void initState() {
    super.initState();
    final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    _googleSignIn = GoogleSignIn(
      scopes: ['email'],
      serverClientId: isAndroid ? Env.googleWebClientId : null,
      clientId: kIsWeb ? Env.googleWebClientId : null,
    );

    if (kIsWeb) {
      _googleSignInSubscription = _googleSignIn.onCurrentUserChanged.listen(
        (GoogleSignInAccount? account) {
          if (account != null && !_isLoading) {
            _processGoogleLink(account);
          }
        },
        onError: (err) {
          debugPrint('[GOOGLE LINK WEB] onCurrentUserChanged error: $err');
        },
      );
    }
  }

  @override
  void dispose() {
    _googleSignInSubscription?.cancel();
    super.dispose();
  }

  Future<void> _processGoogleLink(GoogleSignInAccount googleUser) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;

      if (idToken == null || idToken.isEmpty) {
        throw Exception('Gagal mendapatkan ID Token dari Google.');
      }

      final success = await ref.read(authNotifierProvider.notifier).linkGoogle(idToken);
      if (!mounted) return;

      if (success) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Akun berhasil ditautkan dengan Google! Akses transaksi aktif.'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      } else {
        final authState = ref.read(authNotifierProvider);
        setState(() {
          _errorMessage = authState.error ?? 'Gagal menautkan akun Google.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _handleGoogleLink() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        // User cancelled picker
        if (mounted) setState(() => _isLoading = false);
        return;
      }
      await _processGoogleLink(googleUser);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _handleSimulateGoogleLink() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final success = await ref.read(authNotifierProvider.notifier).simulateGoogleLink();
      if (!mounted) return;

      if (success) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Akun berhasil ditautkan dengan Google (Simulasi Sandbox)! Akses transaksi aktif.'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      } else {
        final authState = ref.read(authNotifierProvider);
        setState(() {
          _errorMessage = authState.error ?? 'Gagal simulasi verifikasi Google.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Icon header
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0F3),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFFD1DC), width: 2),
            ),
            child: const Center(
              child: Icon(
                Icons.verified_user_rounded,
                size: 32,
                color: Color(0xFFFA6978),
              ),
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            'Verifikasi Akun Google',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),

          const Text(
            'Untuk menjaga keamanan komunitas ibu hamil di Prenava dan mencegah transaksi fiktif, Anda wajib menautkan akun dengan Google sebelum dapat menjual barang, membeli produk (checkout), atau menarik saldo dompet.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),

          if (_errorMessage != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626)),
                    ),
                  ),
                ],
              ),
            ),

          // Primary Link Google Button
          if (kIsWeb)
            buildGoogleWebButton(isSignUp: false)
          else
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _handleGoogleLink,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.g_mobiledata, size: 28),
                label: Text(
                  _isLoading ? 'Menautkan Akun...' : 'Tautkan Akun Google',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFA6978),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          const SizedBox(height: 10),

          // Sandbox Simulation Button
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: _isLoading ? null : _handleSimulateGoogleLink,
              icon: const Icon(Icons.bolt_rounded, size: 20, color: Color(0xFF0284C7)),
              label: const Text(
                'Simulasi Verifikasi Google (Sandbox)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0284C7)),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFBAE6FD)),
                backgroundColor: const Color(0xFFF0F9FF),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          TextButton(
            onPressed: _isLoading ? null : () => Navigator.of(context).pop(false),
            child: const Text(
              'Nanti Saja',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
