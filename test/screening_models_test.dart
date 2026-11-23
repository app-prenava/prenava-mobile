import 'package:flutter_test/flutter_test.dart';
import 'package:prenava_mobile/features/screening/data/models/screening_models.dart';

void main() {
  group('Screening Models Test', () {
    test('ScreeningQuestionsResponse parses json accurately', () {
      final json = {
        'version': 'v1',
        'has_completed_screening': false,
        'total_questions': 1,
        'questions': [
          {
            'id': 1,
            'code': 'LIT_01',
            'dimension': 'literacy',
            'dimension_label': 'Pemahaman Kehamilan',
            'question_text': 'Seberapa paham tanda bahaya kehamilan?',
            'order_no': 1,
            'options': [
              {'value': '1', 'label': 'Belum tahu'},
              {'value': '2', 'label': 'Pernah dengar'},
            ],
          }
        ],
      };

      final response = ScreeningQuestionsResponse.fromJson(json);
      expect(response.version, 'v1');
      expect(response.hasCompletedScreening, isFalse);
      expect(response.totalQuestions, 1);
      expect(response.questions.length, 1);

      final q = response.questions.first;
      expect(q.id, 1);
      expect(q.code, 'LIT_01');
      expect(q.dimension, 'literacy');
      expect(q.options.length, 2);
      expect(q.options[0].value, '1');
      expect(q.options[0].label, 'Belum tahu');
    });

    test('ScreeningResultModel parses completed session json accurately', () {
      final json = {
        'has_completed_screening': true,
        'session_id': 10,
        'version': 'v1',
        'completed_at': '2026-11-23T04:06:14.000000Z',
        'dimension_scores': {
          'literacy': 11,
          'nutrition': 44,
          'mental': 78,
          'anc': 67,
        },
        'primary_category': {
          'slug': 'low_literacy',
          'display_name': 'Panduan Dasar Kehamilan',
          'description': 'Edukasi dan panduan dasar seputar kehamilan',
          'badge_color': '#FA6978',
        },
        'secondary_categories': ['nutrition_risk'],
        'recommended_features': [
          {
            'feature_slug': 'tips',
            'title': 'Tips Harian',
            'reason': 'Tingkatkan literasi',
            'route': '/tips',
            'priority': 1,
            'is_secondary_blend': false,
          }
        ],
      };

      final result = ScreeningResultModel.fromJson(json);
      expect(result.hasCompletedScreening, isTrue);
      expect(result.sessionId, 10);
      expect(result.dimensionScores['literacy'], 11);
      expect(result.primaryCategory?.slug, 'low_literacy');
      expect(result.primaryCategory?.displayName, 'Panduan Dasar Kehamilan');
      expect(result.secondaryCategories, ['nutrition_risk']);
      expect(result.recommendedFeatures.length, 1);
      expect(result.recommendedFeatures.first.featureSlug, 'tips');
    });
  });
}
