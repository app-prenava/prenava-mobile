import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../screening/data/models/screening_models.dart';

class RecommendedFeaturesSection extends StatelessWidget {
  final ScreeningResultModel screening;
  final void Function(RecommendedFeatureModel feature) onFeatureTap;

  const RecommendedFeaturesSection({
    super.key,
    required this.screening,
    required this.onFeatureTap,
  });

  static const _dimensionMeta = [
    ('literacy', 'Pemahaman Kehamilan', Icons.menu_book_rounded),
    ('nutrition', 'Gizi & Fisik', Icons.restaurant_rounded),
    ('mental', 'Ketenangan & Emosi', Icons.favorite_rounded),
    ('anc', 'Kontrol Layanan Bidan', Icons.medical_services_rounded),
  ];

  Color _parseHexColor(String? hex) {
    if (hex == null || hex.isEmpty) return const Color(0xFFFA6978);
    final cleaned = hex.replaceFirst('#', '');
    if (cleaned.length == 6) {
      final parsed = int.tryParse('FF$cleaned', radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return const Color(0xFFFA6978);
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Ags', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  IconData _iconForFeature(String slug) {
    switch (slug) {
      case 'tips':
        return Icons.menu_book_rounded;
      case 'local_wisdom':
        return Icons.lightbulb_outline_rounded;
      case 'kalkulator_hpl':
        return Icons.calendar_month_rounded;
      case 'komunitas':
        return Icons.groups_rounded;
      case 'anemia':
        return Icons.bloodtype_rounded;
      case 'stunting':
        return Icons.child_care_rounded;
      case 'hidrasi':
        return Icons.water_drop_rounded;
      case 'olahraga':
        return Icons.accessibility_new_rounded;
      case 'depresi':
        return Icons.psychology_alt_rounded;
      case 'appointment':
        return Icons.event_available_rounded;
      case 'kunjungan':
        return Icons.assignment_rounded;
      case 'bidan_map':
        return Icons.location_on_rounded;
      default:
        return Icons.star_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!screening.hasCompletedScreening) {
      return _buildUnscreenedBanner(context);
    }

    final category = screening.primaryCategory;
    final accentColor = _parseHexColor(category?.badgeColor);
    final completedDateStr = _formatDate(screening.completedAt);

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kartu Hasil Analisis Personalisasi
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFEEEEEE)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Baris Atas: Badge Kategori & Tombol Tawaran Skrining Ulang
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (category != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: accentColor.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Text(
                            category.displayName,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: accentColor,
                            ),
                          ),
                        ),
                      const Spacer(),
                      // Tawaran Skrining Ulang
                      OutlinedButton.icon(
                        onPressed: () => context.push(
                          '/screening',
                          extra: {'isInitial': false},
                        ),
                        icon: Icon(Icons.refresh_rounded, size: 14, color: accentColor),
                        label: Text(
                          'Skrining Ulang',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: accentColor,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: accentColor.withValues(alpha: 0.35)),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Riwayat Skrining',
                        icon: const Icon(Icons.history_rounded, size: 20, color: Color(0xFF757575)),
                        onPressed: () => context.push('/screening/history'),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Judul & Deskripsi Hasil Analisa
                  const Text(
                    'Hasil Analisis Kesiapan Bunda',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D3748),
                    ),
                  ),
                  if (category?.description != null && category!.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      category.description,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF616161),
                        height: 1.45,
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),

                  // Ringkasan 4 Dimensi Kesiapan Maternal
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFA),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF0F0F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Skor 4 Aspek Kesehatan Maternal',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF424242),
                          ),
                        ),
                        const SizedBox(height: 10),
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 12,
                          childAspectRatio: 2.7,
                          children: _dimensionMeta.map((dim) {
                            final score = screening.dimensionScores[dim.$1] ?? 70;
                            final scoreColor = score >= 75
                                ? const Color(0xFF2E7D32)
                                : (score >= 60 ? const Color(0xFF00897B) : const Color(0xFFE67E22));

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  children: [
                                    Icon(dim.$3, size: 13, color: scoreColor),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        dim.$2,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF616161),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Text(
                                      '$score%',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: scoreColor,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: (score / 100.0).clamp(0.0, 1.0),
                                    backgroundColor: const Color(0xFFE0E0E0),
                                    valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
                                    minHeight: 5,
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  if (completedDateStr.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        const Icon(Icons.check_circle_outline_rounded, size: 13, color: Color(0xFF9E9E9E)),
                        const SizedBox(width: 4),
                        Text(
                          'Diselesaikan pada $completedDateStr',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF9E9E9E),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          if (screening.recommendedFeatures.isNotEmpty) ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: const Text(
                'Rekomendasi Fitur Khusus Bunda',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF424242),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 138,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: screening.recommendedFeatures.length,
                itemBuilder: (context, index) {
                  final feature = screening.recommendedFeatures[index];
                  return GestureDetector(
                    onTap: () => onFeatureTap(feature),
                    child: Container(
                      width: 215,
                      margin: const EdgeInsets.only(right: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF9FA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.28),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: accentColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  _iconForFeature(feature.featureSlug),
                                  size: 18,
                                  color: accentColor,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  feature.title,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF2D3748),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: Text(
                              feature.reason,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.grey[700],
                                height: 1.35,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                'Mulai',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: accentColor,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 14,
                                color: accentColor,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUnscreenedBanner(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7F8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFFD1D6)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFA6978).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.assignment_ind_outlined,
                size: 24,
                color: Color(0xFFFA6978),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Personalisasikan Beranda Bunda',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D3748),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Ikuti skrining singkat (±2 menit) agar Prenava dapat menampilkan rekomendasi fitur dan panduan harian yang sesuai kondisi Bunda.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF616161),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () => context.push(
                      '/screening',
                      extra: {'isInitial': false},
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                    label: const Text('Mulai Skrining Personalisasi'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFA6978),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
