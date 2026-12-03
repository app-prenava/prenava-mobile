import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/widgets/google_verification_modal.dart';
import '../../domain/entities/product.dart';
import '../providers/shop_providers.dart';

class AddEditShopPage extends ConsumerStatefulWidget {
  final Product? product;

  const AddEditShopPage({super.key, this.product});

  @override
  ConsumerState<AddEditShopPage> createState() => _AddEditShopPageState();
}

class _AddEditShopPageState extends ConsumerState<AddEditShopPage> {
  final _formKey = GlobalKey<FormState>();
  final _productNameController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController(text: '1');
  final _weightController = TextEditingController(text: '500');
  final _originPostalController = TextEditingController();
  final _descriptionController = TextEditingController();

  bool _allowCod = true;
  bool _allowNationalCourier = true;

  Uint8List? _selectedImageBytes;
  XFile? _selectedImageXFile;
  bool _isEditing = false;
  String? _selectedCategorySlug;

  static const List<Map<String, String>> _categories = [
    {'label': 'Pakaian Hamil & Menyusui', 'slug': 'Pakaian Hamil'},
    {'label': 'Nutrisi & Suplemen Ibu', 'slug': 'Nutrisi & Suplemen'},
    {'label': 'Perlengkapan Bayi & Anak', 'slug': 'Perlengkapan Bayi'},
    {'label': 'Pompa ASI & Aksesoris', 'slug': 'Pompa ASI & Aksesoris'},
    {'label': 'Buku & Edukasi Parenting', 'slug': 'Edukasi & Parenting'},
    {'label': 'Lainnya', 'slug': 'Lainnya'},
  ];

  static const List<String> _forbiddenKeywords = [
    'transfer langsung',
    'tanpa rekber',
    'wa ke',
    'hubungi wa',
    'chat wa',
    '081',
    '082',
    '083',
    '085',
    '087',
    '088',
    '089',
    'slot',
    'pinjol',
    'judi',
    'pulsa',
    'crypto',
  ];

  @override
  void initState() {
    super.initState();
    _isEditing = widget.product != null;

    if (_isEditing) {
      _productNameController.text = widget.product!.productName;
      _priceController.text = widget.product!.price;
      _stockController.text = (widget.product!.stock > 0 ? widget.product!.stock : 1).toString();
      _weightController.text = (widget.product!.weightGram >= 50 ? widget.product!.weightGram : 500).toString();
      _originPostalController.text = widget.product!.originPostalCode ?? '';
      _allowCod = widget.product!.supportsCod;
      _allowNationalCourier = widget.product!.supportsNationalCourier;
      _descriptionController.text = widget.product!.description ?? '';
      _selectedCategorySlug = widget.product!.category;
    }
  }

  @override
  void dispose() {
    _productNameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _weightController.dispose();
    _originPostalController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Ambil dari Kamera'),
                onTap: () {
                  Navigator.pop(context);
                  _getImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(context);
                  _getImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _getImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();

      if (bytes.lengthInBytes > 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ukuran foto terlalu besar, maksimal 1MB'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageXFile = pickedFile;
      });
    }
  }

  Future<void> _handleSubmit() async {
    final authState = ref.read(authNotifierProvider);
    if (authState.user?.isGoogleVerified != true) {
      final verified = await GoogleVerificationModal.show(context);
      if (verified != true) return;
    }
    if (!mounted) return;
    if (!_formKey.currentState!.validate()) return;

    // Validate photo for create
    if (!_isEditing && (_selectedImageBytes == null || _selectedImageXFile == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tambahkan foto produk terlebih dahulu'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Anti-scam keyword filter
    final combinedText = '${_productNameController.text} ${_descriptionController.text}'.toLowerCase();
    for (final word in _forbiddenKeywords) {
      if (combinedText.contains(word)) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.shield_outlined, color: Colors.red),
                SizedBox(width: 8),
                Text('Peringatan Keamanan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            content: const Text(
              'Demi perlindungan bersama, seluruh transaksi di etalase komunitas Prenava diwajibkan menggunakan Rekber Escrow QRIS Duitku. Dilarang mencantumkan nomor kontak pribadi/ajakan transfer langsung di luar aplikasi.',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Saya Mengerti'),
              ),
            ],
          ),
        );
        return;
      }
    }

    if (!_allowCod && !_allowNationalCourier) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal satu metode pengiriman (COD atau Kurir Nasional)'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final methods = <String>[];
    if (_allowCod) {
      methods.add('COD_PMB');
      methods.add('COD_POSYANDU');
    }
    if (_allowNationalCourier) {
      methods.add('NATIONAL_COURIER');
    }

    final data = {
      'product_name': _productNameController.text.trim(),
      'price': _priceController.text.trim().replaceAll('.', ''),
      'stock': int.tryParse(_stockController.text.trim()) ?? 1,
      'weight_gram': int.tryParse(_weightController.text.trim()) ?? 500,
      'shipping_methods': methods.join(','),
      if (_originPostalController.text.trim().isNotEmpty)
        'origin_postal_code': _originPostalController.text.trim(),
      'url': widget.product?.url ?? '',
      'description': _descriptionController.text.trim(),
      if (_selectedCategorySlug != null) 'category': _selectedCategorySlug,
    };

    bool success;
    if (_isEditing) {
      success = await ref.read(shopNotifierProvider.notifier).updateProduct(
            productId: widget.product!.productId!,
            data: data,
            photoPath: _selectedImageXFile?.path,
          );
    } else {
      success = await ref.read(shopNotifierProvider.notifier).createProduct(
            data: data,
            photoPath: _selectedImageXFile!.path,
          );
    }

    if (mounted) {
      final shopState = ref.read(shopNotifierProvider);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(shopState.successMessage ?? 'Berhasil'),
            backgroundColor: const Color(0xFFFA6978),
          ),
        );
        context.pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(shopState.error ?? 'Gagal menyimpan produk'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final shopState = ref.watch(shopNotifierProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
        ),
        title: Text(
          _isEditing ? 'Edit Produk' : 'Tambah Produk',
          style: const TextStyle(
            color: Colors.black87,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (ref.watch(authNotifierProvider).user?.isGoogleVerified != true)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Color(0xFFD97706), size: 22),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Verifikasi Google Diperlukan',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF92400E)),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Tautkan akun Google untuk dapat mempublikasikan barang jualan.',
                            style: TextStyle(fontSize: 12, color: Color(0xFFB45309)),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => GoogleVerificationModal.show(context),
                      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                      child: const Text('Tautkan', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFD97706))),
                    ),
                  ],
                ),
              ),

            // Photo Area - Grab style (minimal, tappable)
            _buildPhotoArea(),

            const SizedBox(height: 24),

            // Product Name
            _buildTextField(
              controller: _productNameController,
              label: 'Nama Produk',
              hint: 'Masukkan nama produk',
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama produk wajib diisi';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            // Price
            _buildTextField(
              controller: _priceController,
              label: 'Harga',
              hint: 'Contoh: 50000',
              keyboardType: TextInputType.number,
              prefixText: 'Rp ',
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Harga wajib diisi';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            // Stock
            _buildTextField(
              controller: _stockController,
              label: 'Jumlah Stok (Unit)',
              hint: 'Contoh: 1 untuk barang unik, atau 5 untuk suplemen/buku',
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Jumlah stok wajib diisi';
                }
                final parsed = int.tryParse(value.trim());
                if (parsed == null || parsed < 1) {
                  return 'Stok minimal adalah 1 unit';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            // Weight (gram) & Origin Postal Code
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildTextField(
                    controller: _weightController,
                    label: 'Berat Produk (gram)',
                    hint: 'Contoh: 500',
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      final parsed = int.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed < 50 || parsed > 50000) {
                        return 'Berat 50 - 50.000 gr';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTextField(
                    controller: _originPostalController,
                    label: 'Kode Pos Asal',
                    hint: 'Contoh: 40132',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Shipping Methods Selection
            const Text(
              'Metode Pengiriman Didukung',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  label: const Text('COD PMB / Posyandu'),
                  selected: _allowCod,
                  selectedColor: const Color(0xFFFFE4E9),
                  checkmarkColor: const Color(0xFFFA6978),
                  onSelected: (v) => setState(() => _allowCod = v),
                ),
                FilterChip(
                  label: const Text('Kurir Nasional (Biteship)'),
                  selected: _allowNationalCourier,
                  selectedColor: const Color(0xFFFFE4E9),
                  checkmarkColor: const Color(0xFFFA6978),
                  onSelected: (v) => setState(() => _allowNationalCourier = v),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Category Dropdown
            _buildCategoryDropdown(),

            const SizedBox(height: 20),

            // Description
            _buildTextField(
              controller: _descriptionController,
              label: 'Deskripsi',
              hint: 'Ceritakan produk secara singkat',
              maxLines: 4,
              alignLabelWithHint: true,
            ),

            const SizedBox(height: 100), // Space for bottom button
          ],
        ),
      ),
      // Sticky CTA - Grab style
      bottomNavigationBar: Container(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: MediaQuery.of(context).padding.bottom + 12,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: shopState.isLoading ? null : _handleSubmit,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFA6978),
            disabledBackgroundColor: Colors.grey[300],
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
          ),
          child: shopState.isLoading
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Text(
                  _isEditing ? 'Simpan Perubahan' : 'Tambah Produk',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildPhotoArea() {
    final hasImage = _selectedImageBytes != null ||
        (_isEditing && widget.product?.photo != null && widget.product!.photo!.isNotEmpty);

    return GestureDetector(
      onTap: _pickImage,
      child: CustomPaint(
        painter: hasImage ? null : DashedBorderPainter(
          color: Colors.grey[400]!,
          strokeWidth: 1.5,
          gap: 6,
          radius: 12,
        ),
        child: Container(
          height: 160,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: hasImage
            ? Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _selectedImageBytes != null
                        ? Image.memory(
                            _selectedImageBytes!,
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          )
                        : Image.network(
                            widget.product!.photo!,
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => _buildPhotoPlaceholder(),
                          ),
                  ),
                  // Edit overlay
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.edit,
                            color: Colors.white,
                            size: 14,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Ubah',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : _buildPhotoPlaceholder(),
        ),
      ),
    );
  }

  Widget _buildPhotoPlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_a_photo_outlined,
          size: 36,
          color: Colors.grey[500],
        ),
        const SizedBox(height: 8),
        Text(
          'Tambah foto produk',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? prefixText,
    int maxLines = 1,
    bool alignLabelWithHint = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixText: prefixText,
        alignLabelWithHint: alignLabelWithHint,
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        labelStyle: TextStyle(
          color: Colors.grey[600],
          fontSize: 15,
        ),
        hintStyle: TextStyle(
          color: Colors.grey[400],
          fontSize: 14,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFFA6978), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedCategorySlug,
      decoration: InputDecoration(
        labelText: 'Kategori',
        labelStyle: TextStyle(
          color: Colors.grey[600],
          fontSize: 15,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFFA6978), width: 1.5),
        ),
      ),
      hint: Text(
        'Pilih kategori',
        style: TextStyle(
          color: Colors.grey[400],
          fontSize: 14,
        ),
      ),
      icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey[600]),
      items: _categories
          .map((c) => DropdownMenuItem(
                value: c['slug']!,
                child: Text(c['label']!),
              ))
          .toList(),
      onChanged: (value) {
        setState(() {
          _selectedCategorySlug = value;
        });
      },
    );
  }
}

// Custom painter for dashed border
class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;
  final double radius;

  DashedBorderPainter({
    required this.color,
    this.strokeWidth = 1.5,
    this.gap = 6,
    this.radius = 12,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Radius.circular(radius),
      ),
    );

    // Create dashed effect
    final dashPath = Path();
    const dashWidth = 8.0;
    
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        dashPath.addPath(
          metric.extractPath(distance, distance + dashWidth),
          Offset.zero,
        );
        distance += dashWidth + gap;
      }
    }

    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
