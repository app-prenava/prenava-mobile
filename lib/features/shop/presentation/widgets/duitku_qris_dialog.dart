import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/shop_order_providers.dart';
import 'shop_feedback_ui.dart';

class DuitkuQrisDialog extends ConsumerStatefulWidget {
  final String orderNumber;
  final double totalAmount;
  final String paymentGateway;
  final bool isNationalCourier;
  final double? platformFee;
  final String? qrString;
  final String? paymentUrl;
  final String? initialPin;
  final VoidCallback? onPaymentSuccess;

  const DuitkuQrisDialog({
    super.key,
    required this.orderNumber,
    required this.totalAmount,
    this.paymentGateway = 'DUITKU',
    this.isNationalCourier = false,
    this.platformFee,
    this.qrString,
    this.paymentUrl,
    this.initialPin,
    this.onPaymentSuccess,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String orderNumber,
    required double totalAmount,
    String paymentGateway = 'DUITKU',
    bool isNationalCourier = false,
    double? platformFee,
    String? qrString,
    String? paymentUrl,
    String? initialPin,
    VoidCallback? onPaymentSuccess,
  }) {
    return showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Pembayaran Pesanan',
      barrierColor: Colors.black.withValues(alpha: 0.5),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (ctx, _, __) => const SizedBox.shrink(),
      transitionBuilder: (ctx, animation, _, __) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
            child: DuitkuQrisDialog(
              orderNumber: orderNumber,
              totalAmount: totalAmount,
              paymentGateway: paymentGateway,
              isNationalCourier: isNationalCourier,
              platformFee: platformFee,
              qrString: qrString,
              paymentUrl: paymentUrl,
              initialPin: initialPin,
              onPaymentSuccess: onPaymentSuccess,
            ),
          ),
        );
      },
    );
  }

  @override
  ConsumerState<DuitkuQrisDialog> createState() => _DuitkuQrisDialogState();
}

class _DuitkuQrisDialogState extends ConsumerState<DuitkuQrisDialog> {
  bool _isChecking = false;
  bool _isSimulating = false;
  bool _isPaid = false;
  String? _currentPin;
  Timer? _pollingTimer;
  Timer? _countdownTimer;
  int _remainingSeconds = 15 * 60;

  String get _formattedTime {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _currentPin = widget.initialPin;
    // Countdown timer 15 menit
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
      }
    });

    // Polling berkala setiap 7 detik untuk memeriksa apakah webhook/pembayaran sudah masuk
    _pollingTimer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (!_isPaid && mounted) {
        _checkStatus(showFeedback: false);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkStatus({bool showFeedback = true}) async {
    if (_isChecking) return;
    setState(() => _isChecking = true);

    final isPaid = await ref
        .read(shopOrdersProvider.notifier)
        .checkPaymentStatus(widget.orderNumber);

    if (!mounted) return;
    setState(() => _isChecking = false);

    if (isPaid) {
      _pollingTimer?.cancel();
      setState(() => _isPaid = true);
      if (widget.onPaymentSuccess != null) {
        widget.onPaymentSuccess!();
      }
    } else if (showFeedback) {
      final isMidtrans = widget.paymentGateway.toUpperCase() == 'MIDTRANS';
      ShopToast.show(
        context,
        title: 'Menunggu Pembayaran',
        message: isMidtrans
            ? 'Pembayaran belum terdeteksi. Silakan selesaikan transaksi melalui Midtrans.'
            : 'Pembayaran belum terdeteksi. Silakan selesaikan transaksi QRIS.',
        type: ShopToastType.warning,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> _simulatePayment() async {
    if (_isSimulating) return;
    setState(() => _isSimulating = true);

    final result = await ref
        .read(shopOrdersProvider.notifier)
        .simulateSandboxPayment(widget.orderNumber);

    if (!mounted) return;
    setState(() => _isSimulating = false);

    if (result != null || _isPaid) {
      _pollingTimer?.cancel();
      final pin = result?['handshake_pin']?.toString();
      setState(() {
        if (!widget.isNationalCourier && pin != null && pin.isNotEmpty) {
          _currentPin = pin;
        }
        _isPaid = true;
      });
      if (widget.onPaymentSuccess != null) {
        widget.onPaymentSuccess!();
      }
    } else {
      ShopToast.show(
        context,
        title: 'Simulasi Gagal',
        message: 'Simulasi pembayaran gagal atau pesanan sudah dibayar sebelumnya.',
        type: ShopToastType.error,
      );
    }
  }

  Future<void> _launchPaymentUrl() async {
    final url = widget.paymentUrl;
    if (url != null && url.isNotEmpty) {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    final qrData = widget.qrString ?? widget.orderNumber;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isPaid) ...[
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.75, end: 1.0),
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutBack,
                  builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF059669).withValues(alpha: 0.22),
                        width: 4,
                      ),
                    ),
                    child: const Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 46),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pembayaran Berhasil!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.isNationalCourier
                      ? 'Dana Anda tersimpan aman di Rekber Prenava. Pesanan telah diteruskan ke penjual untuk diproses dan dikirim via kurir nasional.'
                      : 'Dana Anda tersimpan aman di Rekber Prenava. Silakan temui penjual di PMB/Posyandu dan tunjukkan PIN Serah Terima Anda.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
                ),
                const SizedBox(height: 16),
                if (!widget.isNationalCourier && _currentPin != null && _currentPin!.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0F3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFA6978)),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'PIN SERAH TERIMA COD',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFFA6978)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _currentPin!,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 8,
                            color: Color(0xFFFA6978),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFA6978),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Lihat Pesanan Saya', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ] else ...[
                // QRIS View Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.paymentGateway.toUpperCase() == 'MIDTRANS'
                          ? 'Pembayaran Midtrans Snap'
                          : 'Pembayaran QRIS',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20, color: Colors.grey),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Total: ${currencyFormat.format(widget.totalAmount)}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFFA6978),
                  ),
                ),
                Text(
                  widget.platformFee != null
                      ? 'Sudah termasuk biaya layanan ${currencyFormat.format(widget.platformFee)}'
                      : 'Sudah termasuk biaya layanan Rekber Prenava',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(height: 12),

                // Countdown Timer Badge (15 Menit)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _remainingSeconds > 180 ? const Color(0xFFFEF3C7) : const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _remainingSeconds > 180 ? const Color(0xFFFDE68A) : const Color(0xFFFECACA),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        size: 14,
                        color: _remainingSeconds > 180 ? const Color(0xFFD97706) : const Color(0xFFDC2626),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _remainingSeconds > 0
                            ? 'Batas Bayar: $_formattedTime'
                            : 'Waktu Pembayaran Habis',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _remainingSeconds > 180 ? const Color(0xFF92400E) : const Color(0xFF991B1B),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Local Native QR Code (Duitku) or Midtrans Snap Portal Button
                if (widget.paymentGateway.toUpperCase() == 'MIDTRANS' &&
                    widget.paymentUrl != null &&
                    widget.paymentUrl!.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFBAE6FD)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.payment_rounded, size: 42, color: Color(0xFF0369A1)),
                        const SizedBox(height: 8),
                        const Text(
                          'Pilih metode bayar (QRIS, Virtual Account, GoPay, ShopeePay) melalui halaman aman Midtrans Snap.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Color(0xFF0C4A6E), height: 1.4),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: const Text('Buka Pembayaran Midtrans'),
                            onPressed: () async {
                              final uri = Uri.tryParse(widget.paymentUrl!);
                              if (uri != null && await canLaunchUrl(uri)) {
                                await launchUrl(uri, mode: LaunchMode.externalApplication);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0369A1),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    width: 200,
                    height: 200,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[300]!),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: QrImageView(
                        data: qrData,
                        version: QrVersions.auto,
                        size: 184.0,
                        backgroundColor: Colors.white,
                        errorStateBuilder: (cxt, err) {
                          return const Center(
                            child: Icon(Icons.qr_code_2, size: 100, color: Colors.grey),
                          );
                        },
                      ),
                    ),
                  ),

                const SizedBox(height: 12),
                Text(
                  'No: ${widget.orderNumber}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 16),

                // Action Buttons
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isChecking ? null : () => _checkStatus(showFeedback: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFA6978),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: _isChecking
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Cek Status Pembayaran', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),

                if (widget.paymentGateway.toUpperCase() != 'MIDTRANS' &&
                    widget.paymentUrl != null &&
                    widget.paymentUrl!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _launchPaymentUrl,
                    icon: const Icon(Icons.open_in_browser, size: 16, color: Color(0xFFFA6978)),
                    label: const Text(
                      'Buka Halaman Pembayaran Duitku',
                      style: TextStyle(color: Color(0xFFFA6978), fontSize: 13),
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Column(
                    children: [
                      const Text(
                        'Mode Pengujian Sandbox:',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF475569)),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _isSimulating ? null : _simulatePayment,
                          icon: _isSimulating
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.flash_on, size: 16, color: Color(0xFFD97706)),
                          label: const Text(
                            'Simulasi Bayar Sukses (Sandbox)',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFD97706)),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFF59E0B)),
                            backgroundColor: const Color(0xFFFEF3C7),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
