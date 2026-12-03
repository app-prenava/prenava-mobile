import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/widgets/google_verification_modal.dart';
import '../providers/shop_providers.dart';
import '../providers/shop_order_providers.dart';
import '../widgets/duitku_qris_dialog.dart';

class ShopDetailPage extends ConsumerStatefulWidget {
  final String productId;

  const ShopDetailPage({super.key, required this.productId});

  @override
  ConsumerState<ShopDetailPage> createState() => _ShopDetailPageState();
}

class _ShopDetailPageState extends ConsumerState<ShopDetailPage> {
  int _currentRating = 0;
  final TextEditingController _reviewController = TextEditingController();
  bool _isSubmittingReview = false;
  bool _isFavorited = false;

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _launchUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw Exception('Could not launch $url');
      }
    } catch (e) {
      debugPrint('Error launching URL: $e');
    }
  }

  void _showCheckoutSheet(BuildContext context, dynamic product) {
    final currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final rawPrice = double.tryParse(product.price.toString().replaceAll('.', '').replaceAll(',', '')) ?? 0.0;
    const platformFee = 1500.0;
    final int availableStock = (product.stock is int && product.stock > 0) ? product.stock : 1;
    final int maxQty = availableStock > 10 ? 10 : availableStock;
    int selectedQuantity = 1;
    String selectedShippingMode = 'COD_PMB';
    final locationController = TextEditingController(text: 'PMB Bidan Terdekat / Posyandu');
    final recipientNameController = TextEditingController();
    final recipientPhoneController = TextEditingController();
    final destAddressController = TextEditingController();
    final destPostalController = TextEditingController();
    List<Map<String, dynamic>> courierRates = [];
    Map<String, dynamic>? selectedRate;
    bool isLoadingRates = false;
    String? ratesError;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isNational = selectedShippingMode == 'NATIONAL_COURIER';
          final shippingCost = isNational
              ? ((selectedRate?['price'] as num?)?.toDouble() ?? 0.0)
              : 0.0;
          final totalProductsAmount = rawPrice * selectedQuantity;
          final totalAmount = totalProductsAmount + shippingCost + platformFee;

          Future<void> fetchRates() async {
            final postal = destPostalController.text.trim();
            if (postal.length < 5) {
              setSheetState(() => ratesError = 'Masukkan kode pos 5 digit terlebih dahulu.');
              return;
            }
            setSheetState(() {
              isLoadingRates = true;
              ratesError = null;
            });
            try {
              final rates = await ref.read(shopRemoteDatasourceProvider).getShippingRates(
                    productId: product.productId,
                    quantity: selectedQuantity,
                    destinationPostalCode: postal,
                  );
              setSheetState(() {
                courierRates = rates;
                selectedRate = rates.isNotEmpty ? rates.first : null;
                isLoadingRates = false;
                if (rates.isEmpty) {
                  ratesError = 'Tidak ada layanan kurir tersedia untuk kode pos ini.';
                }
              });
            } catch (e) {
              setSheetState(() {
                isLoadingRates = false;
                ratesError = e.toString().replaceAll('Exception: ', '');
              });
            }
          }

          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.88,
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Ringkasan Pesanan C2C', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(sheetCtx)),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(product.productName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text('Penjual: ${product.sellerName ?? "Bunda Komunitas"}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 14),

                  // Quantity Selector
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Jumlah Pembelian', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text('Sisa stok: $availableStock unit', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                          ],
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline, color: Color(0xFFFA6978)),
                              onPressed: selectedQuantity > 1
                                  ? () => setSheetState(() {
                                        selectedQuantity--;
                                        selectedRate = null;
                                        courierRates = [];
                                      })
                                  : null,
                            ),
                            Container(
                              constraints: const BoxConstraints(minWidth: 32),
                              alignment: Alignment.center,
                              child: Text(
                                '$selectedQuantity',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline, color: Color(0xFFFA6978)),
                              onPressed: selectedQuantity < maxQty
                                  ? () => setSheetState(() {
                                        selectedQuantity++;
                                        selectedRate = null;
                                        courierRates = [];
                                      })
                                  : null,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Hybrid Shipping Mode Selector
                  const Text('Metode Pengiriman:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('COD PMB (Rp 0)', style: TextStyle(fontSize: 12)),
                          selected: !isNational,
                          selectedColor: const Color(0xFFFFE4E9),
                          onSelected: (_) => setSheetState(() => selectedShippingMode = 'COD_PMB'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Kurir Nasional', style: TextStyle(fontSize: 12)),
                          selected: isNational,
                          selectedColor: const Color(0xFFFFE4E9),
                          onSelected: (_) => setSheetState(() => selectedShippingMode = 'NATIONAL_COURIER'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (!isNational) ...[
                    TextField(
                      controller: locationController,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.location_on_outlined, size: 20, color: Color(0xFFFA6978)),
                        hintText: 'Lokasi PMB Bidan / Posyandu',
                        filled: true,
                        fillColor: const Color(0xFFF8F9FA),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ] else ...[
                    TextField(
                      controller: recipientNameController,
                      decoration: InputDecoration(
                        labelText: 'Nama Penerima',
                        filled: true,
                        fillColor: const Color(0xFFF8F9FA),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: recipientPhoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Nomor HP Penerima',
                        filled: true,
                        fillColor: const Color(0xFFF8F9FA),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: destAddressController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Alamat Lengkap Tujuan (Jalan, RT/RW, Kec, Kota)',
                        filled: true,
                        fillColor: const Color(0xFFF8F9FA),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: destPostalController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Kode Pos Tujuan',
                              hintText: 'Contoh: 60261',
                              filled: true,
                              fillColor: const Color(0xFFF8F9FA),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: isLoadingRates ? null : fetchRates,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFA6978),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: isLoadingRates
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('Cek Ongkir', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                    if (ratesError != null) ...[
                      const SizedBox(height: 6),
                      Text(ratesError!, style: const TextStyle(fontSize: 11, color: Colors.red)),
                    ],
                    if (courierRates.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Text('Pilih Layanan Ekspedisi (Biteship):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      ...courierRates.take(5).map((rate) {
                        final isSelected = selectedRate == rate;
                        return InkWell(
                          onTap: () => setSheetState(() => selectedRate = rate),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFFFF0F3) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected ? const Color(0xFFFA6978) : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${rate['courier_name']} - ${rate['courier_service_name']}',
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        'Estimasi: ${rate['duration']}',
                                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  currencyFormat.format((rate['price'] as num?)?.toDouble() ?? 0),
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFFA6978)),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ],

                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F9FA),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Harga Produk ($selectedQuantity pcs)', style: const TextStyle(fontSize: 13, color: Colors.grey)),
                            Text(currencyFormat.format(totalProductsAmount), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          ],
                        ),
                        if (isNational) ...[
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Ongkos Kirim Nasional', style: TextStyle(fontSize: 13, color: Colors.grey)),
                              Text(currencyFormat.format(shippingCost), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Biaya Platform (Rekber Escrow)', style: TextStyle(fontSize: 13, color: Colors.grey)),
                            Text(currencyFormat.format(platformFee), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          ],
                        ),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total Pembayaran', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                            Text(currencyFormat.format(totalAmount), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFFFA6978))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0F3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.shield_outlined, size: 18, color: Color(0xFFFA6978)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isNational
                                ? 'Pembayaran aman dengan Rekber Prenava. Dana cair ke penjual setelah paket diterima pembeli.'
                                : 'Pembayaran aman dengan Rekber Prenava (berlaku 15 menit). Dana baru diserahkan ke penjual setelah PIN 4 digit diverifikasi di tempat.',
                            style: const TextStyle(fontSize: 11, color: Color(0xFFFA6978)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: isSubmitting
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.qr_code_2),
                      label: Text(isSubmitting ? 'Memproses Tagihan...' : 'Bayar Sekarang'),
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              final nav = Navigator.of(sheetCtx);
                              final rootCtx = context;
                              final productIdInt = product.productId;
                              if (productIdInt == null) {
                                ScaffoldMessenger.of(rootCtx).showSnackBar(const SnackBar(content: Text('ID Produk tidak valid')));
                                return;
                              }
                              if (isNational) {
                                if (recipientNameController.text.trim().isEmpty ||
                                    recipientPhoneController.text.trim().isEmpty ||
                                    destAddressController.text.trim().isEmpty ||
                                    destPostalController.text.trim().length < 5 ||
                                    selectedRate == null) {
                                  setSheetState(() => ratesError = 'Lengkapi alamat penerima dan pilih kurir terlebih dahulu.');
                                  return;
                                }
                              }
                              setSheetState(() => isSubmitting = true);

                              final res = await ref.read(shopOrdersProvider.notifier).checkout(
                                    productId: productIdInt,
                                    quantity: selectedQuantity,
                                    shippingMethod: selectedShippingMode,
                                    pickupLocation: isNational ? null : locationController.text.trim(),
                                    courierCode: isNational ? selectedRate!['courier_code']?.toString() : null,
                                    courierService: isNational ? selectedRate!['courier_service_code']?.toString() : null,
                                    shippingCost: isNational ? shippingCost : null,
                                    recipientName: isNational ? recipientNameController.text.trim() : null,
                                    recipientPhone: isNational ? recipientPhoneController.text.trim() : null,
                                    destinationAddress: isNational ? destAddressController.text.trim() : null,
                                    destinationPostalCode: isNational ? destPostalController.text.trim() : null,
                                  );

                              if (!mounted) return;
                              setSheetState(() => isSubmitting = false);
                              nav.pop();

                              if (res != null) {
                                final orderNum = res['order_number']?.toString() ?? '';
                                final totalAmt = (res['total_amount'] as num?)?.toDouble() ?? totalAmount;
                                final gatewayName = res['payment']?['payment_gateway']?.toString() ?? 'DUITKU';
                                final qrStr = res['payment']?['qr_string']?.toString();
                                final payUrl = res['payment']?['payment_url']?.toString();
                                final pin = res['handshake_pin']?.toString();

                                if (context.mounted) {
                                  DuitkuQrisDialog.show(
                                    context,
                                    orderNumber: orderNum,
                                    totalAmount: totalAmt,
                                    paymentGateway: gatewayName,
                                    qrString: qrStr,
                                    paymentUrl: payUrl,
                                    initialPin: pin,
                                  );
                                }
                              } else {
                                final errMsg = ref.read(shopOrdersProvider).errorMessage ?? 'Gagal membuat pesanan.';
                                if (rootCtx.mounted) {
                                  ScaffoldMessenger.of(rootCtx).showSnackBar(
                                  SnackBar(
                                    content: Text(errMsg),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFA6978),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shopState = ref.watch(shopNotifierProvider);
    final authState = ref.watch(authNotifierProvider);
    final currentUserId = authState.user?.id;

    final allProducts = shopState.products;

    if (shopState.isLoading && allProducts.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Detail Produk'),
          backgroundColor: const Color(0xFFFA6978),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final productIndex = allProducts.indexWhere(
      (p) => p.productId.toString() == widget.productId,
    );

    if (productIndex == -1) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Produk Tidak Ditemukan'),
          backgroundColor: const Color(0xFFFA6978),
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 80, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('Produk tidak ditemukan'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFA6978),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      );
    }

    final product = allProducts[productIndex];
    final isMyProduct = product.userId == currentUserId;
    final reviewsAsync =
        ref.watch(productReviewsProvider(product.productId ?? 0));

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product image
                SizedBox(
                  height: 400,
                  width: double.infinity,
                  child: product.photo != null && product.photo!.isNotEmpty
                      ? Image.network(
                          product.photo!,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: Colors.grey[200],
                              child: const Icon(
                                Icons.image_not_supported,
                                size: 100,
                              ),
                            );
                          },
                        )
                      : Container(
                          color: Colors.grey[200],
                          child: const Icon(
                            Icons.image,
                            size: 100,
                            color: Colors.grey,
                          ),
                        ),
                ),

                // Details
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name
                      Text(
                        product.productName,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Rating summary
                      Row(
                        children: [
                          Icon(
                            Icons.star,
                            size: 20,
                            color: product.ratingCount > 0
                                ? Colors.amber
                                : Colors.grey[400],
                          ),
                          const SizedBox(width: 6),
                          Text(
                            product.ratingCount > 0
                                ? product.averageRating.toStringAsFixed(1)
                                : 'Belum ada rating',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (product.ratingCount > 0) ...[
                            const SizedBox(width: 4),
                            Text(
                              '(${product.ratingCount} review)',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Price
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFA6978)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Harga',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              'Rp ${product.price}',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFFA6978),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Stock availability badge
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: product.stock > 0
                                  ? (product.stock <= 2 ? const Color(0xFFFEF3C7) : const Color(0xFFECFDF5))
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: product.stock > 0
                                    ? (product.stock <= 2 ? const Color(0xFFFDE68A) : const Color(0xFFA7F3D0))
                                    : const Color(0xFFCBD5E1),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  product.stock > 0
                                      ? (product.stock <= 2 ? Icons.warning_amber_rounded : Icons.check_circle_outline)
                                      : Icons.remove_circle_outline,
                                  size: 14,
                                  color: product.stock > 0
                                      ? (product.stock <= 2 ? const Color(0xFFD97706) : const Color(0xFF059669))
                                      : const Color(0xFF64748B),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  product.stock > 0
                                      ? (product.stock <= 2 ? 'Sisa sedikit: ${product.stock} unit' : 'Stok Tersedia: ${product.stock} unit')
                                      : 'Stok Habis / Terjual',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: product.stock > 0
                                        ? (product.stock <= 2 ? const Color(0xFF92400E) : const Color(0xFF065F46))
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Seller info
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isMyProduct
                              ? const Color(0xFFE3F2FD)
                              : Colors.grey[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isMyProduct
                                ? const Color(0xFF42A5F5)
                                : Colors.grey[200]!,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: isMyProduct
                                  ? const Color(0xFF42A5F5)
                                  : const Color(0xFFFFB6C1),
                              radius: 24,
                              child: Icon(
                                isMyProduct ? Icons.person : Icons.store,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isMyProduct
                                        ? 'Produk Saya'
                                        : (product.sellerName ??
                                            'Produk Komunitas'),
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: isMyProduct
                                          ? const Color(0xFF1976D2)
                                          : Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    isMyProduct
                                        ? 'Anda adalah penjual'
                                        : 'Penjual',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isMyProduct)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF42A5F5),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'MILIK SAYA',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Description
                      const Text(
                        'Deskripsi',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        (product.description?.isNotEmpty ?? false)
                            ? product.description!
                            : '-',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.black87,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Reviews list
                      _buildReviewsSection(
                        reviewsAsync,
                        currentUserId,
                        product.productId ?? 0,
                      ),

                      const SizedBox(height: 24),

                      // Review form
                      _buildReviewForm(product.productId ?? 0),

                      const SizedBox(height: 32),

                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('Keranjang'),
                                    content: const Text(
                                        'Fitur keranjang akan segera hadir!'),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context),
                                        child: const Text('OK'),
                                      ),
                                    ],
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                    color: Color(0xFFFA6978)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Keranjang',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFFA6978),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: Builder(
                              builder: (ctx) {
                                final isOutOfStock = product.stock <= 0 || product.status == 'SOLD_OUT';

                                return ElevatedButton(
                                  onPressed: isOutOfStock
                                      ? null
                                      : () async {
                                          if (product.productId != null) {
                                            if (authState.user?.isGoogleVerified != true) {
                                              final verified = await GoogleVerificationModal.show(context);
                                              if (verified != true) return;
                                            }
                                            if (!context.mounted) return;
                                            _showCheckoutSheet(context, product);
                                          } else {
                                            _launchUrl(product.url);
                                          }
                                        },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFFA6978),
                                    disabledBackgroundColor: const Color(0xFFE2E8F0),
                                    disabledForegroundColor: const Color(0xFF94A3B8),
                                    foregroundColor: Colors.white,
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    elevation: 0,
                                  ),
                                  child: Text(
                                    isOutOfStock ? 'Stok Habis' : 'Beli Sekarang',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Back + actions
          Positioned(
            top: 40,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () => context.pop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_back,
                      color: Colors.black87,
                      size: 20,
                    ),
                  ),
                ),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _isFavorited = !_isFavorited;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(_isFavorited
                                ? 'Produk ditambahkan ke favorit'
                                : 'Produk dihapus dari favorit'),
                            backgroundColor: const Color(0xFFFA6978),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _isFavorited ? Icons.favorite : Icons.favorite_border,
                          color: _isFavorited ? Colors.red : Colors.black87,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        final allProducts = ref.read(shopNotifierProvider).products;
                        final product = allProducts.firstWhere(
                          (p) => p.productId.toString() == widget.productId,
                        );
                        Share.share(
                          'Lihat produk ini di Prenava: ${product.productName}\n${product.url}',
                          subject: 'Rekomendasi Produk Prenava',
                        );
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.share,
                          color: Colors.black87,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsSection(
    AsyncValue<List<dynamic>> reviewsAsync,
    int? currentUserId,
    int productId,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ulasan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        reviewsAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(
                color: Color(0xFFFA6978),
              ),
            ),
          ),
          error: (e, _) => Text(
            'Gagal memuat ulasan: ${e.toString().replaceAll('Exception: ', '')}',
            style: TextStyle(
              fontSize: 13,
              color: Colors.red[400],
            ),
          ),
          data: (reviews) {
            if (reviews.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.star, color: Colors.grey, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Belum ada ulasan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[800],
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: reviews.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final review = reviews[index];
                final isMine =
                    currentUserId != null && review.userId == currentUserId;

                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor:
                                const Color(0xFFFA6978).withValues(alpha: 0.15),
                            backgroundImage: review.userProfileImage != null &&
                                    review.userProfileImage!.isNotEmpty
                                ? NetworkImage(review.userProfileImage!)
                                : null,
                            child: review.userProfileImage == null ||
                                    review.userProfileImage!.isEmpty
                                ? const Icon(
                                    Icons.person,
                                    size: 18,
                                    color: Color(0xFFFA6978),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  review.userName,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: List.generate(5, (i) {
                                    return Icon(
                                      i < review.rating
                                          ? Icons.star
                                          : Icons.star_border,
                                      size: 14,
                                      color: Colors.amber,
                                    );
                                  }),
                                ),
                              ],
                            ),
                          ),
                          if (isMine)
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 18,
                                color: Colors.redAccent,
                              ),
                              onPressed: () =>
                                  _deleteReview(review.id, productId),
                            ),
                        ],
                      ),
                      if (review.comment != null &&
                          review.comment!.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          review.comment!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildReviewForm(int productId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Beri Ulasan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(5, (index) {
            final starIndex = index + 1;
            final isSelected = _currentRating >= starIndex;
            return IconButton(
              padding: EdgeInsets.zero,
              icon: Icon(
                isSelected ? Icons.star : Icons.star_border,
                color: Colors.amber,
              ),
              onPressed: () {
                setState(() {
                  _currentRating = starIndex;
                });
              },
            );
          }),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _reviewController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Bagikan pengalamanmu dengan produk ini...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            filled: true,
            fillColor: Colors.grey[50],
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton(
            onPressed:
                _isSubmittingReview ? null : () => _submitReview(productId),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFA6978),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: _isSubmittingReview
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Kirim',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Future<void> _submitReview(int productId) async {
    if (_currentRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih rating terlebih dahulu'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSubmittingReview = true;
    });

    try {
      final repository = ref.read(shopRepositoryProvider);
      await repository.upsertReview(
        productId: productId,
        rating: _currentRating,
        comment: _reviewController.text.trim(),
      );

      ref.invalidate(productReviewsProvider(productId));
      await ref.read(shopNotifierProvider.notifier).refreshProducts();

      _reviewController.clear();
      setState(() {
        _currentRating = 0;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Review berhasil dikirim'),
          backgroundColor: Color(0xFF4CAF50),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mengirim review: ${e.toString().replaceAll('Exception: ', '')}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmittingReview = false;
        });
      }
    }
  }

  Future<void> _deleteReview(int reviewId, int productId) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Ulasan'),
        content: const Text('Apakah kamu yakin ingin menghapus ulasan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: Color(0xFFFA6978)),
            ),
          ),
        ],
      ),
    );

    if (shouldDelete != true) return;

    try {
      final repository = ref.read(shopRepositoryProvider);
      await repository.deleteReview(productId: productId, reviewId: reviewId);

      ref.invalidate(productReviewsProvider(productId));
      await ref.read(shopNotifierProvider.notifier).refreshProducts();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ulasan berhasil dihapus'),
          backgroundColor: Color(0xFFFA6978),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menghapus ulasan: ${e.toString().replaceAll('Exception: ', '')}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

