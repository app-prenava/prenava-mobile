import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/product.dart';
import '../providers/shop_order_providers.dart';
import '../providers/shop_providers.dart';
import '../widgets/duitku_qris_dialog.dart';
import '../widgets/shop_feedback_ui.dart';
import 'shop_orders_page.dart';

class ShopCheckoutPage extends ConsumerStatefulWidget {
  final Product product;

  const ShopCheckoutPage({super.key, required this.product});

  @override
  ConsumerState<ShopCheckoutPage> createState() => _ShopCheckoutPageState();
}

class _ShopCheckoutPageState extends ConsumerState<ShopCheckoutPage> {
  static const _primaryColor = Color(0xFFFA6978);
  static const _surfaceBg = Color(0xFFF8FAFC);
  static const _textPrimary = Color(0xFF1E293B);
  static const _textSecondary = Color(0xFF64748B);
  static const _borderColor = Color(0xFFE2E8F0);

  final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  late int _quantity;
  late int _availableStock;
  late int _maxQty;
  late double _unitPrice;
  late bool _supportsCod;
  late bool _supportsNational;
  String _shippingMode = 'COD_PMB';

  // Active gateway info from backend
  String _activeGatewayProvider = 'DUITKU';
  String _activeGatewayLabel = 'Duitku QRIS';
  double _platformFee = 1500.0;
  bool _isLoadingGateway = true;

  // Form controllers
  final _pickupLocationController = TextEditingController(
    text: 'PMB Bidan Terdekat / Posyandu',
  );
  final _recipientNameController = TextEditingController();
  final _recipientPhoneController = TextEditingController();
  final _areaSearchController = TextEditingController();
  final _destAddressController = TextEditingController();
  final _destPostalController = TextEditingController();
  final _notesController = TextEditingController();

  // Area search & Biteship rates state
  Timer? _areaDebounce;
  List<Map<String, dynamic>> _areaSuggestions = [];
  String? _selectedAreaId;
  String? _selectedAreaName;
  bool _isSearchingArea = false;

  List<Map<String, dynamic>> _courierRates = [];
  Map<String, dynamic>? _selectedRate;
  bool _isLoadingRates = false;
  String? _ratesError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _availableStock = widget.product.stock > 0 ? widget.product.stock : 1;
    _maxQty = _availableStock > 10 ? 10 : _availableStock;
    _quantity = 1;
    _unitPrice = _parsePrice(widget.product.price);

    final methods = widget.product.shippingMethods.toUpperCase();
    _supportsCod = methods.contains('COD') || methods.isEmpty;
    // Pastikan opsi Kurir Nasional selalu tersedia pada mini e-commerce nasional
    // termasuk untuk produk lama yang kolom shipping_methods-nya masih default COD.
    _supportsNational = true;
    _shippingMode = _supportsCod ? 'COD_PMB' : 'NATIONAL_COURIER';

    final user = ref.read(authNotifierProvider).user;
    if (user != null && user.name.trim().isNotEmpty) {
      _recipientNameController.text = user.name.trim();
    }

    _loadActivePaymentGateway();
  }

  @override
  void dispose() {
    _areaDebounce?.cancel();
    _pickupLocationController.dispose();
    _recipientNameController.dispose();
    _recipientPhoneController.dispose();
    _areaSearchController.dispose();
    _destAddressController.dispose();
    _destPostalController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  double _parsePrice(String raw) {
    final trimmed = raw.trim();
    // Handle decimal database string like "200000.00" vs Indonesian format "200.000"
    if (RegExp(r'^\d+\.\d{1,2}$').hasMatch(trimmed)) {
      return double.tryParse(trimmed) ?? 0.0;
    }
    return double.tryParse(trimmed.replaceAll('.', '').replaceAll(',', '')) ?? 0.0;
  }

  Future<void> _loadActivePaymentGateway() async {
    final info = await ref.read(shopRemoteDatasourceProvider).getActivePaymentGateway();
    if (!mounted) return;
    final provider = (info['provider']?.toString() ?? 'DUITKU').toUpperCase();
    final fee = (info['platform_fee'] as num?)?.toDouble() ?? 1500.0;
    setState(() {
      _activeGatewayProvider = provider;
      _activeGatewayLabel = provider == 'MIDTRANS'
          ? 'Midtrans (QRIS, VA, GoPay, ShopeePay)'
          : 'Duitku QRIS';
      _platformFee = fee;
      _isLoadingGateway = false;
    });
  }

  void _onAreaQueryChanged(String query) {
    _areaDebounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.length < 3) {
      setState(() {
        _areaSuggestions = [];
        _isSearchingArea = false;
      });
      return;
    }

    setState(() => _isSearchingArea = true);
    _areaDebounce = Timer(const Duration(milliseconds: 450), () async {
      try {
        final results = await ref
            .read(shopRemoteDatasourceProvider)
            .searchShippingAreas(trimmed);
        if (!mounted) return;
        setState(() {
          _areaSuggestions = results;
          _isSearchingArea = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _areaSuggestions = [];
          _isSearchingArea = false;
        });
      }
    });
  }

  void _selectArea(Map<String, dynamic> area) {
    final postal = area['postal_code']?.toString() ?? '';
    final areaName = area['name']?.toString() ?? '';
    final areaId = area['id']?.toString();

    setState(() {
      _selectedAreaId = areaId;
      _selectedAreaName = areaName;
      _areaSearchController.text = areaName;
      if (postal.isNotEmpty) {
        _destPostalController.text = postal;
      }
      _areaSuggestions = [];
      _ratesError = null;
    });

    if (postal.length >= 5) {
      _fetchRates();
    }
  }

  Future<void> _fetchRates() async {
    final postal = _destPostalController.text.trim();
    if (postal.length < 5) {
      setState(() {
        _ratesError = 'Masukkan kode pos 5 digit atau pilih kecamatan di atas.';
      });
      return;
    }
    final productId = widget.product.productId;
    if (productId == null) return;

    setState(() {
      _isLoadingRates = true;
      _ratesError = null;
    });

    try {
      final rates = await ref.read(shopRemoteDatasourceProvider).getShippingRates(
            productId: productId,
            quantity: _quantity,
            destinationPostalCode: postal,
            destinationAreaId: _selectedAreaId,
          );

      rates.sort((a, b) {
        final pa = (a['price'] as num?)?.toDouble() ?? 0;
        final pb = (b['price'] as num?)?.toDouble() ?? 0;
        return pa.compareTo(pb);
      });

      if (!mounted) return;
      setState(() {
        _courierRates = rates;
        _selectedRate = rates.isNotEmpty ? rates.first : null;
        _isLoadingRates = false;
        if (rates.isEmpty) {
          _ratesError = 'Tidak ada layanan kurir tersedia untuk kode pos $postal.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingRates = false;
        _ratesError = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  bool get _isNational => _shippingMode == 'NATIONAL_COURIER';

  double get _shippingCost =>
      _isNational ? ((_selectedRate?['price'] as num?)?.toDouble() ?? 0.0) : 0.0;

  double get _productsSubtotal => _unitPrice * _quantity;

  double get _totalAmount => _productsSubtotal + _shippingCost + _platformFee;

  int get _totalWeightGram => (widget.product.weightGram > 0 ? widget.product.weightGram : 500) * _quantity;

  String get _formattedWeight {
    if (_totalWeightGram >= 1000) {
      final kg = _totalWeightGram / 1000.0;
      return '${kg.toStringAsFixed(kg == kg.roundToDouble() ? 0 : 1)} kg';
    }
    return '$_totalWeightGram gr';
  }

  Future<void> _submitOrder() async {
    final productId = widget.product.productId;
    if (productId == null) {
      _showSnack('ID Produk tidak valid.', isError: true);
      return;
    }

    if (_isNational) {
      if (_recipientNameController.text.trim().isEmpty) {
        _showSnack('Nama penerima wajib diisi.', isError: true);
        return;
      }
      if (_recipientPhoneController.text.trim().length < 9) {
        _showSnack('Nomor HP penerima wajib diisi dengan benar.', isError: true);
        return;
      }
      if (_destAddressController.text.trim().isEmpty) {
        _showSnack('Alamat lengkap tujuan wajib diisi.', isError: true);
        return;
      }
      if (_destPostalController.text.trim().length < 5) {
        _showSnack('Kode pos tujuan (5 digit) wajib diisi.', isError: true);
        return;
      }
      if (_selectedRate == null) {
        _showSnack('Silakan cek ongkir dan pilih layanan ekspedisi.', isError: true);
        return;
      }
    } else {
      if (_pickupLocationController.text.trim().isEmpty) {
        _showSnack('Lokasi titik temu COD wajib diisi.', isError: true);
        return;
      }
    }

    setState(() => _isSubmitting = true);

    final res = await ref.read(shopOrdersProvider.notifier).checkout(
          productId: productId,
          quantity: _quantity,
          shippingMethod: _shippingMode,
          pickupLocation: _isNational ? null : _pickupLocationController.text.trim(),
          courierCode: _isNational ? _selectedRate!['courier_code']?.toString() : null,
          courierService: _isNational ? _selectedRate!['courier_service_code']?.toString() : null,
          shippingCost: _isNational ? _shippingCost : null,
          recipientName: _isNational ? _recipientNameController.text.trim() : null,
          recipientPhone: _isNational ? _recipientPhoneController.text.trim() : null,
          destinationAddress: _isNational ? _destAddressController.text.trim() : null,
          destinationPostalCode: _isNational ? _destPostalController.text.trim() : null,
          notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
        );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res == null) {
      final errMsg = ref.read(shopOrdersProvider).errorMessage ?? 'Gagal membuat pesanan.';
      _showSnack(errMsg, isError: true);
      return;
    }

    await _showOrderCreatedModal(res);
  }

  Future<void> _showOrderCreatedModal(Map<String, dynamic> orderData) async {
    final orderNumber = orderData['order_number']?.toString() ?? '';
    final totalAmt = double.tryParse(orderData['total_amount']?.toString() ?? '') ?? _totalAmount;
    final platformFeeAmt = double.tryParse(orderData['platform_fee']?.toString() ?? '') ?? _platformFee;
    final payment = (orderData['payment'] as Map<String, dynamic>?) ?? {};
    final gatewayName = payment['payment_gateway']?.toString() ?? _activeGatewayProvider;
    final qrStr = payment['qr_string']?.toString();
    final payUrl = payment['payment_url']?.toString();
    final isNationalOrder = orderData['shipping_method']?.toString() == 'NATIONAL_COURIER';
    final pin = isNationalOrder ? null : orderData['handshake_pin']?.toString();
    final isMidtrans = gatewayName.toUpperCase() == 'MIDTRANS';

    final action = await showGeneralDialog<String>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Pesanan Berhasil Dibuat',
      barrierColor: Colors.black.withValues(alpha: 0.48),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (ctx, _, __) => const SizedBox.shrink(),
      transitionBuilder: (dialogCtx, animation, _, __) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
            child: Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              backgroundColor: Colors.white,
              elevation: 0,
              insetPadding: const EdgeInsets.symmetric(horizontal: 22),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF059669).withValues(alpha: 0.22),
                          width: 4,
                        ),
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        color: Color(0xFF059669),
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Pesanan Berhasil Dibuat',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: _textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Stok produk telah diamankan selama 15 menit. Selesaikan pembayaran agar pesanan segera diproses.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: _textSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _surfaceBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _borderColor),
                      ),
                      child: Column(
                        children: [
                          _summaryRow('No. Pesanan', orderNumber, boldValue: true),
                          const SizedBox(height: 6),
                          _summaryRow(
                            'Pengiriman',
                            isNationalOrder
                                ? 'Kurir Nasional (${(_selectedRate?['courier_name'] ?? '').toString()})'
                                : 'COD PMB / Posyandu',
                          ),
                          const SizedBox(height: 6),
                          _summaryRow(
                            'Gateway Bayar',
                            isMidtrans ? 'Midtrans Snap' : 'Duitku QRIS',
                          ),
                          const Divider(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total Tagihan',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: _textPrimary,
                                ),
                              ),
                              Text(
                                _currencyFormat.format(totalAmt),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: _primaryColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(dialogCtx).pop('pay_now'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          isMidtrans ? 'Bayar Sekarang via Midtrans' : 'Bayar Sekarang',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () => Navigator.of(dialogCtx).pop('pay_later'),
                        style: TextButton.styleFrom(
                          foregroundColor: _textSecondary,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        child: const Text(
                          'Bayar Nanti (Ke Pesanan Saya)',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    if (!mounted) return;

    if (action == 'pay_now') {
      final paid = await DuitkuQrisDialog.show(
        context,
        orderNumber: orderNumber,
        totalAmount: totalAmt,
        paymentGateway: gatewayName,
        isNationalCourier: isNationalOrder,
        platformFee: platformFeeAmt,
        qrString: qrStr,
        paymentUrl: payUrl,
        initialPin: pin,
      );
      if (!mounted) return;
      if (paid == true) {
        _goToOrdersPage();
      } else {
        _goToOrdersPage();
      }
    } else if (action == 'pay_later') {
      _goToOrdersPage();
    }
  }

  void _goToOrdersPage() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ShopOrdersPage()),
    );
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ShopToast.show(
      context,
      title: isError ? 'Periksa Data Checkout' : 'Berhasil',
      message: message,
      type: isError ? ShopToastType.error : ShopToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _surfaceBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 19, color: _textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Checkout Pesanan',
          style: TextStyle(
            color: _textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: _borderColor),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          _buildProductCard(),
          const SizedBox(height: 14),
          _buildShippingMethodCard(),
          const SizedBox(height: 14),
          _isNational ? _buildNationalAddressAndCourierCard() : _buildCodLocationCard(),
          const SizedBox(height: 14),
          _buildPaymentBreakdownCard(),
        ],
      ),
      bottomNavigationBar: _buildStickyBottomBar(),
    );
  }

  Widget _buildProductCard() {
    return _sectionCard(
      title: 'Ringkasan Produk',
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 68,
                  height: 68,
                  color: const Color(0xFFF1F5F9),
                  child: (widget.product.photo != null && widget.product.photo!.isNotEmpty)
                      ? Image.network(
                          widget.product.photo!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.shopping_bag_outlined,
                            color: Color(0xFF94A3B8),
                          ),
                        )
                      : const Icon(
                          Icons.shopping_bag_outlined,
                          color: Color(0xFF94A3B8),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.product.productName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Penjual: ${widget.product.sellerName ?? "Bunda Komunitas"}',
                      style: const TextStyle(fontSize: 12, color: _textSecondary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _currencyFormat.format(_unitPrice),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: _primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: _borderColor),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Jumlah Pembelian',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Stok tersedia: $_availableStock unit  |  Berat total: $_formattedWeight',
                    style: const TextStyle(fontSize: 11.5, color: _textSecondary),
                  ),
                ],
              ),
              Container(
                decoration: BoxDecoration(
                  color: _surfaceBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _borderColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _qtyButton(
                      icon: Icons.remove,
                      enabled: _quantity > 1,
                      onTap: () {
                        setState(() {
                          _quantity--;
                          _selectedRate = null;
                          _courierRates = [];
                        });
                        if (_isNational && _destPostalController.text.trim().length >= 5) {
                          _fetchRates();
                        }
                      },
                    ),
                    SizedBox(
                      width: 34,
                      child: Text(
                        '$_quantity',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _textPrimary,
                        ),
                      ),
                    ),
                    _qtyButton(
                      icon: Icons.add,
                      enabled: _quantity < _maxQty,
                      onTap: () {
                        setState(() {
                          _quantity++;
                          _selectedRate = null;
                          _courierRates = [];
                        });
                        if (_isNational && _destPostalController.text.trim().length >= 5) {
                          _fetchRates();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qtyButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(
          icon,
          size: 16,
          color: enabled ? _primaryColor : const Color(0xFFCBD5E1),
        ),
      ),
    );
  }

  Widget _buildShippingMethodCard() {
    return _sectionCard(
      title: 'Metode Pengiriman',
      child: Row(
        children: [
          if (_supportsCod)
            Expanded(
              child: _shippingOptionTile(
                selected: !_isNational,
                icon: Icons.handshake_outlined,
                title: 'COD PMB / Posyandu',
                subtitle: 'Gratis Ongkir\nVerifikasi PIN',
                onTap: () => setState(() => _shippingMode = 'COD_PMB'),
              ),
            ),
          if (_supportsCod && _supportsNational) const SizedBox(width: 10),
          if (_supportsNational)
            Expanded(
              child: _shippingOptionTile(
                selected: _isNational,
                icon: Icons.local_shipping_outlined,
                title: 'Kurir Nasional',
                subtitle: 'JNE, J&T, SiCepat\nKirim se-Indonesia',
                onTap: () => setState(() => _shippingMode = 'NATIONAL_COURIER'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _shippingOptionTile({
    required bool selected,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF1F3) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? _primaryColor : _borderColor,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? _primaryColor : _textSecondary,
                ),
                Icon(
                  selected ? Icons.radio_button_checked : Icons.radio_button_off,
                  size: 18,
                  color: selected ? _primaryColor : const Color(0xFFCBD5E1),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: selected ? _textPrimary : const Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: _textSecondary,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCodLocationCard() {
    return _sectionCard(
      title: 'Titik Temu Serah Terima (COD)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _pickupLocationController,
            decoration: _inputDecoration(
              label: 'Lokasi PMB Bidan / Posyandu',
              hint: 'Contoh: PMB Bidan Sari, Kec. Coblong',
              prefixIcon: Icons.location_on_outlined,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _notesController,
            maxLines: 2,
            decoration: _inputDecoration(
              label: 'Catatan untuk Penjual (Opsional)',
              hint: 'Contoh: Ketemu setelah jadwal periksa pagi',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNationalAddressAndCourierCard() {
    final cheapestPrice = _courierRates.isNotEmpty
        ? ((_courierRates.first['price'] as num?)?.toDouble() ?? 0.0)
        : null;

    return _sectionCard(
      title: 'Alamat Penerima & Ekspedisi',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _recipientNameController,
            textCapitalization: TextCapitalization.words,
            decoration: _inputDecoration(
              label: 'Nama Penerima',
              hint: 'Nama lengkap penerima paket',
              prefixIcon: Icons.person_outline,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _recipientPhoneController,
            keyboardType: TextInputType.phone,
            decoration: _inputDecoration(
              label: 'Nomor HP / WhatsApp Penerima',
              hint: '08xxxxxxxxxx',
              prefixIcon: Icons.phone_outlined,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _areaSearchController,
            onChanged: _onAreaQueryChanged,
            decoration: _inputDecoration(
              label: 'Cari Kecamatan / Kota Tujuan',
              hint: 'Ketik minimal 3 huruf, misal: Tegalsari, Coblong',
              prefixIcon: Icons.search,
              suffix: _isSearchingArea
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: _primaryColor),
                      ),
                    )
                  : (_areaSearchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18, color: _textSecondary),
                          onPressed: () {
                            setState(() {
                              _areaSearchController.clear();
                              _areaSuggestions = [];
                              _selectedAreaId = null;
                              _selectedAreaName = null;
                            });
                          },
                        )
                      : null),
            ),
          ),
          if (_areaSuggestions.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              constraints: const BoxConstraints(maxHeight: 190),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _borderColor),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _areaSuggestions.length,
                separatorBuilder: (_, __) => const Divider(height: 1, color: _borderColor),
                itemBuilder: (ctx, idx) {
                  final area = _areaSuggestions[idx];
                  final name = area['name']?.toString() ?? '-';
                  final postal = area['postal_code']?.toString() ?? '';
                  return ListTile(
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    leading: const Icon(Icons.place_outlined, size: 18, color: _primaryColor),
                    title: Text(
                      name,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _textPrimary),
                    ),
                    subtitle: postal.isNotEmpty
                        ? Text('Kode Pos: $postal', style: const TextStyle(fontSize: 11, color: _textSecondary))
                        : null,
                    onTap: () => _selectArea(area),
                  );
                },
              ),
            ),
          ],
          if (_selectedAreaName != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.check_circle_outline, size: 14, color: Color(0xFF059669)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Area terpilih: $_selectedAreaName',
                    style: const TextStyle(fontSize: 11.5, color: Color(0xFF059669), fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            controller: _destAddressController,
            maxLines: 2,
            decoration: _inputDecoration(
              label: 'Alamat Lengkap (Jalan, No. Rumah, RT/RW)',
              hint: 'Nama jalan, nomor rumah, patokan',
              prefixIcon: Icons.home_outlined,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _destPostalController,
                  keyboardType: TextInputType.number,
                  maxLength: 5,
                  decoration: _inputDecoration(
                    label: 'Kode Pos (5 Digit)',
                    hint: 'Contoh: 60261',
                    prefixIcon: Icons.markunread_mailbox_outlined,
                  ).copyWith(counterText: ''),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoadingRates ? null : _fetchRates,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _textPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _isLoadingRates
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Cek Ongkir', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
          if (_ratesError != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Text(
                _ratesError!,
                style: const TextStyle(fontSize: 12, color: Color(0xFFB91C1C)),
              ),
            ),
          ],
          if (_courierRates.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Pilih Layanan Ekspedisi (Biteship)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            ..._courierRates.take(6).map((rate) {
              final isSelected = _selectedRate == rate;
              final price = (rate['price'] as num?)?.toDouble() ?? 0.0;
              final isCheapest = cheapestPrice != null && price == cheapestPrice;

              return InkWell(
                onTap: () => setState(() => _selectedRate = rate),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFFFF1F3) : _surfaceBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected ? _primaryColor : _borderColor,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                        size: 18,
                        color: isSelected ? _primaryColor : const Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    '${rate['courier_name'] ?? ''} - ${rate['courier_service_name'] ?? ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: _textPrimary,
                                    ),
                                  ),
                                ),
                                if (isCheapest) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFECFDF5),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'Termurah',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF047857),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Estimasi tiba: ${rate['duration'] ?? '-'}',
                              style: const TextStyle(fontSize: 11, color: _textSecondary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _currencyFormat.format(price),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: _primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: 8),
          TextField(
            controller: _notesController,
            maxLines: 2,
            decoration: _inputDecoration(
              label: 'Catatan Pengiriman (Opsional)',
              hint: 'Contoh: Bungkus rapi, titip di satpam jika tidak ada orang',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentBreakdownCard() {
    return _sectionCard(
      title: 'Rincian Pembayaran',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _surfaceBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _borderColor),
            ),
            child: Row(
              children: [
                Icon(
                  _activeGatewayProvider == 'MIDTRANS'
                      ? Icons.account_balance_wallet_outlined
                      : Icons.qr_code_2,
                  size: 18,
                  color: _textPrimary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Gateway Pembayaran Aktif',
                        style: TextStyle(fontSize: 11, color: _textSecondary),
                      ),
                      Text(
                        _isLoadingGateway ? 'Memuat gateway aktif...' : _activeGatewayLabel,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _summaryRow(
            'Subtotal Produk ($_quantity barang)',
            _currencyFormat.format(_productsSubtotal),
          ),
          const SizedBox(height: 8),
          _summaryRow(
            _isNational ? 'Ongkos Kirim Nasional' : 'Ongkos Kirim (COD)',
            _isNational ? _currencyFormat.format(_shippingCost) : 'Gratis',
          ),
          const SizedBox(height: 8),
          _summaryRow(
            'Biaya Layanan Rekber',
            _currencyFormat.format(_platformFee),
          ),
          const Divider(height: 22, color: _borderColor),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Pembayaran',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _textPrimary,
                ),
              ),
              Text(
                _currencyFormat.format(_totalAmount),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1F3),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.verified_user_outlined, size: 17, color: _primaryColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _isNational
                        ? 'Transaksi dilindungi Rekber Prenava. Dana baru dicairkan ke penjual setelah paket diterima pembeli.'
                        : 'Transaksi dilindungi Rekber Prenava. Dana baru dicairkan ke penjual setelah PIN serah terima 4 digit diverifikasi di lokasi COD.',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF9F1239),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStickyBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _borderColor)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).padding.bottom + 12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total Bayar',
                  style: TextStyle(fontSize: 11.5, color: _textSecondary),
                ),
                Text(
                  _currencyFormat.format(_totalAmount),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: _primaryColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: _isSubmitting ? null : _submitOrder,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              disabledBackgroundColor: const Color(0xFFFDA4AF),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text(
                    'Buat Pesanan & Bayar',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool boldValue = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12.5, color: _textSecondary)),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: boldValue ? FontWeight.bold : FontWeight.w600,
              color: _textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    IconData? prefixIcon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(fontSize: 12.5, color: _textSecondary),
      hintStyle: const TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
      prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 19, color: _textSecondary) : null,
      suffixIcon: suffix,
      filled: true,
      fillColor: _surfaceBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _primaryColor, width: 1.4),
      ),
    );
  }
}
