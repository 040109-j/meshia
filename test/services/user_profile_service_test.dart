import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kondate_app/services/user_profile_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await UserProfileService().initialize();
  });

  group('UserProfileService', () {
    test('初期値が正しい', () {
      final s = UserProfileService();
      expect(s.gender, '未回答');
      expect(s.people, 1);
      expect(s.maxCookMinutes, 0);
      expect(s.allergens, []);
      expect(s.customAvoidFoods, []);
      expect(s.isOnboardingDone, false);
    });

    test('性別を保存・取得できる', () async {
      final s = UserProfileService();
      await s.saveGender('男性');
      expect(s.gender, '男性');
    });

    test('人数を保存・取得できる', () async {
      final s = UserProfileService();
      await s.savePeople(3);
      expect(s.people, 3);
    });

    test('調理時間を保存・取得できる', () async {
      final s = UserProfileService();
      await s.saveMaxCookMinutes(30);
      expect(s.maxCookMinutes, 30);
    });

    test('allAvoidFoods はアレルゲンと苦手食材を結合する', () async {
      final s = UserProfileService();
      await s.saveAllergens(['えび', '小麦']);
      await s.saveCustomAvoidFoods(['パクチー']);
      expect(s.allAvoidFoods, ['えび', '小麦', 'パクチー']);
    });

    test('オンボーディング完了フラグを設定できる', () async {
      final s = UserProfileService();
      expect(s.isOnboardingDone, false);
      await s.markOnboardingDone();
      expect(s.isOnboardingDone, true);
    });

    test('initialize() で保存済みの値を復元する', () async {
      SharedPreferences.setMockInitialValues({
        'profile_gender': '女性',
        'profile_people': 2,
        'profile_max_cook_minutes': 45,
        'profile_allergens': ['えび'],
        'profile_custom_avoid_foods': ['レバー'],
        'profile_onboarding_done': true,
      });
      await UserProfileService().initialize();
      final s = UserProfileService();
      expect(s.gender, '女性');
      expect(s.people, 2);
      expect(s.maxCookMinutes, 45);
      expect(s.allergens, ['えび']);
      expect(s.customAvoidFoods, ['レバー']);
      expect(s.isOnboardingDone, true);
    });
  });
}
