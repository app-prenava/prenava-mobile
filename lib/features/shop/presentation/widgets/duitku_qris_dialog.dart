import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/shop_order_providers.dart';

class DuitkuQrisDialog extends ConsumerStatefulWidget {
  final String orderNumber;
  final double totalAmount;
  final String? qrString;
  final String? paymentUrl;
  final String? initialPin;
  final VoidCallback? onPaymentSuccess;

  const DuitkuQrisDialog({
    super.key,
    required this.orderNumber,
    required this.totalAmount,
    this.qrString,
    this.paymentUrl,
    this.initialPin,
    this.onPaymentSuccess,
  });

  static Future<void> show(
    BuildContext context, {
    required String orderNumber,
    required double totalAmount,
    String? qrString,
    String? paymentUrl,
    String? initialPin,
    VoidCallback? onPaymentSuccess,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => DuitkuQrisDialog(
        orderNumber: orderNumber,
        totalAmount: totalAmount,
        qrString: qrString,
        paymentUrl: paymentUrl,
        initialPin: initialPin,
        onPaymentSuccess: onPaymentSuccess,
      ),
    );
  }

  @override
  ConsumerState<DuitkuQrisDialog> createState() => _DuitkuQrisDialogState();
}

class _DuitkuQrisDialogState extends ConsumerState<DuitkuQrisDialog> {
  bool _isChecking = false;
  bool _isPaid = false;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    // Polling berkala setiap 7 detik untuk memeriksa apakah webhook/pembayaran sudah masuk
    _pollingTimer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (!_isPaid && mounted) {
        _checkStatus(showFeedback: false);
      }
    });
  }

  @override
  void dispose() {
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pembayaran belum terdeteksi. Silakan selesaikan transaksi QRIS.'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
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
    final qrImageUrl = 'https://api.qrserver.com/v1/create-qr-code/?size=300x300&data=${Uri.encodeComponent(qrData)}';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isPaid) ...[
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F5E9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle, color: Color(0xFF2E7D32), size: 48),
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
              const Text(
                'Dana Anda tersimpan aman di Rekber Prenava. Silakan temui penjual di PMB/Posyandu dan tunjukkan PIN Serah Terima Anda.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
              ),
              const SizedBox(height: 16),
              if (widget.initialPin != null) ...[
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
                        widget.initialPin!,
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
                  onPressed: () => Navigator.of(context).pop(),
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
                  const Text(
                    'Pembayaran QRIS',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
              const Text(
                'Sudah termasuk biaya platform Rp 1.500',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(height: 16),

              // QR Image Container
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
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Image.network(
                  qrImageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const Center(child: CircularProgressIndicator(strokeWidth: 2));
                  },
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Icon(Icons.qr_code_2, size: 100, color: Colors.grey),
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

              if (widget.paymentUrl != null && widget.paymentUrl!.isNotEmpty) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _launchPaymentUrl,
                  child: const Text(
                    'Buka di Simulator / Browser',
                    style: TextStyle(color: Color(0xFFFA6978), fontSize: 13),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
