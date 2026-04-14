import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kondate_app/services/usage_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('UsageService keyword counter', () {
    test('初期状態でキーワード利用可能', () async {
      final service = UsageService();
      expect(await service.canUseKeywordToday(), true);
    });

    test('キーワードを1回使うと利用不可になる', () async {
      final service = UsageService();
      await service.incrementKeyword();
      expect(await service.canUseKeywordToday(), false);
    });

    test('getRemainingKeywordCount は初期状態で1を返す', () async {
      final service = UsageService();
      expect(await service.getRemainingKeywordCount(), 1);
    });

    test('incrementKeyword 後は0を返す', () async {
      final service = UsageService();
      await service.incrementKeyword();
      expect(await service.getRemainingKeywordCount(), 0);
    });
  });
}
