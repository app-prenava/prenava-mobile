import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prenava_mobile/shared/widgets/widgets.dart';
import 'package:prenava_mobile/shared/widgets/feature_guide_page.dart';
import 'package:prenava_mobile/shared/providers/guide_provider.dart';
import '../providers/shop_providers.dart';
import '../../domain/entities/product.dart';
import 'shop_orders_page.dart';

class ShopPage extends ConsumerStatefulWidget {
  const ShopPage({super.key});

  @override
  ConsumerState<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends ConsumerState<ShopPage> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final List<Map<String, String?>> _categories = const [
    {'label': 'All', 'slug': null},
    {'label': 'Vitamin', 'slug': 'vitamin'},
    {'label': 'Makanan', 'slug': 'makanan'},
    {'label': 'Peralatan Bayi', 'slug': 'peralatan_bayi'},
    {'label': 'Kesehatan', 'slug': 'kesehatan'},
    {'label': 'Lainnya', 'slug': 'lainnya'},
  ];
  int _selectedCategory = 0;
  bool _hasSeenGuide = true;
  bool _guideChecked = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _checkGuide();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(shopNotifierProvider.notifier).loadProducts();
    });
  }

  Future<void> _checkGuide() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool('has_seen_shop_guide') ?? false;
    if (mounted) {
      setState(() {
        _hasSeenGuide = seen;
        _guideChecked = true;
      });
      if (!seen) {
        guideVisibleNotifier.value = true;
      }
    }
  }

  Future<void> _dismissGuide() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_shop_guide', true);
    if (mounted) {
      guideVisibleNotifier.value = false;
      setState(() => _hasSeenGuide = true);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent * 0.9) {
      final slug = _categories[_selectedCategory]['slug'];
      ref.read(shopNotifierProvider.notifier).loadProducts(loadMore: true, category: slug);
    }
  }

  void _onSearchChanged(String query) {
    ref.read(shopNotifierProvider.notifier).filterProducts(query);
  }

  void _onCategoryChanged(int index) {
    setState(() => _selectedCategory = index);
    final slug = _categories[index]['slug'];
    ref.read(shopNotifierProvider.notifier).loadProducts(category: slug);
  }

  @override
  Widget build(BuildContext context) {
    if (_guideChecked && !_hasSeenGuide) {
      return FeatureGuidePage(
        title: 'Belanja Prenava',
        subtitle: 'Produk kehamilan terpercaya',
        accentColor: const Color(0xFFFA6978),
        onDone: _dismissGuide,
        items: const [
          GuideItem(
            title: 'Jelajahi Produk',
            description: 'Temukan berbagai produk kehamilan mulai dari vitamin, makanan sehat, hingga peralatan bayi.',
            icon: Icons.shopping_bag_outlined,
          ),
          GuideItem(
            title: 'Kategori Produk',
            description: 'Filter produk berdasarkan kategori: Vitamin, Makanan, Peralatan Bayi, Kesehatan, dan lainnya.',
            icon: Icons.category_outlined,
          ),
          GuideItem(
            title: 'Jual Produk',
            description: 'Ketuk tombol (+) di bawah untuk menjual produk Anda sendiri. Lengkapi foto, deskripsi, dan harga.',
            icon: Icons.add_circle_outline,
          ),
          GuideItem(
            title: 'Detail Produk',
            description: 'Ketuk produk untuk melihat detail lengkap, termasuk deskripsi, harga, dan cara menghubungi penjual.',
            icon: Icons.info_outline,
          ),
          GuideItem(
            title: 'Cari Produk',
            description: 'Gunakan fitur pencarian untuk menemukan produk yang Anda butuhkan dengan cepat.',
            icon: Icons.search,
          ),
        ],
      );
    }

    final shopState = ref.watch(shopNotifierProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Header Section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 50, 16, 16),
            decoration: const BoxDecoration(
              color: Color(0xFFFA6978),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Belanja',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Kebutuhan Bunda & Si Kecil Ada Disini',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.receipt_long_outlined, color: Colors.white, size: 24),
                      tooltip: 'Pesanan Saya',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ShopOrdersPage()),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.account_balance_wallet_outlined, color: Colors.white, size: 24),
                      tooltip: 'Dompet Saya',
                      onPressed: () => context.push('/wallet'),
                    ),
                  ],
                ),
              ],
            ),
          ),

                // Search Bar
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    style: const TextStyle(color: Colors.black87),
                    decoration: InputDecoration(
                      hintText: 'Cari Produk',
                      hintStyle: TextStyle(color: Colors.grey[400]),
                      prefixIcon: Icon(Icons.search, color: Colors.grey[500], size: 18),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: Color(0xFFFA6978)),
                      ),
                    ),
                  ),
                ),

                // Categories tabs
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    height: 26,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _categories.length,
                      separatorBuilder: (context, index) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final bool active = _selectedCategory == index;
                        return GestureDetector(
                          onTap: () => _onCategoryChanged(index),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _categories[index]['label']!,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                  color: active ? const Color(0xFFFA6978) : Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                height: 2,
                                width: 18,
                                decoration: BoxDecoration(
                                  color: active ? const Color(0xFFFA6978) : Colors.transparent,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 2),

                // Products Grid
                Expanded(
                  child: shopState.isLoading && shopState.products.isEmpty
                      ? GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.55,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: 6,
                          itemBuilder: (context, index) => const ProductSkeleton(),
                        )
                      : RefreshIndicator(
                          onRefresh: () => ref.read(shopNotifierProvider.notifier).loadProducts(category: _categories[_selectedCategory]['slug']),
                          child: shopState.displayProducts.isEmpty
                              ? ListView(
                                  physics: const AlwaysScrollableScrollPhysics(),
                                  children: [
                                    const SizedBox(height: 40),
                                    _buildEmptyState(context),
                                  ],
                                )
                              : GridView.builder(
                                  controller: _scrollController,
                                  physics: const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    childAspectRatio: 0.55,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                  ),
                                  itemCount: shopState.displayProducts.length +
                                      (shopState.hasMore && shopState.searchQuery.isEmpty ? 1 : 0),
                                  itemBuilder: (context, index) {
                                    if (index == shopState.displayProducts.length) {
                                      return const Center(
                                        child: Padding(
                                          padding: EdgeInsets.all(16),
                                          child: CircularProgressIndicator(color: Color(0xFFFA6978)),
                                        ),
                                      );
                                    }

                                    final product = shopState.displayProducts[index];
                                    return _buildProductCard(product);
                                  },
                                ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildProductCard(Product product) {
    return GestureDetector(
      onTap: () => context.push('/shop/detail/${product.productId}'),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              child: AspectRatio(
                aspectRatio: 1,
                child: product.photo != null && product.photo!.isNotEmpty
                    ? Image.network(
                        product.photo!,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            color: Colors.grey[200],
                            child: Center(
                              child: CircularProgressIndicator(
                                value: loadingProgress.expectedTotalBytes != null
                                    ? loadingProgress.cumulativeBytesLoaded /
                                        loadingProgress.expectedTotalBytes!
                                    : null,
                                color: const Color(0xFFFA6978),
                              ),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          debugPrint('Image load error for: ${product.photo}');
                          debugPrint('Error: $error');
                          return Container(
                            color: Colors.grey[200],
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
                                const SizedBox(height: 4),
                                Text(
                                  'Failed to load',
                                  style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          );
                        },
                      )
                    : Container(
                        color: Colors.grey[200],
                        child: const Icon(Icons.image, size: 50, color: Colors.grey),
                      ),
              ),
            ),
            // Product Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      product.productName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Rating row
                  Row(
                    children: [
                      Icon(
                        Icons.star,
                        size: 14,
                        color: product.ratingCount > 0
                            ? Colors.amber
                            : Colors.grey[400],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        product.ratingCount > 0
                            ? (product.averageRating)
                                .toStringAsFixed(1)
                            : 'Belum ada rating',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (product.ratingCount > 0) ...[
                        const SizedBox(width: 4),
                        Text(
                          '(${product.ratingCount})',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Rp ${product.price}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFA6978),
                        ),
                      ),
                      if (product.stock <= 0 || product.status == 'SOLD_OUT')
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Habis',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        )
                      else if (product.stock <= 2)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Sisa ${product.stock}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shopping_bag_outlined,
            size: 100,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada produk saat ini.',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'Di fitur Belanja, Anda bisa menemukan perlengkapan bayi dan ibu hamil. Silakan tambah produk baru untuk mulai berjualan atau berbelanja!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[500],
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => context.push('/shop/add'),
            icon: const Icon(Icons.add),
            label: const Text('Tambah Produk'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFA6978),
                            foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
