import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/main/main_shell.dart';

import '../../helper/fakes.dart';

const _profile = UserProfile(
  ageGroup: AgeGroup.thirties,
  monthlyIncome: 3000000,
);

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  // 앱을 켤 때는 스플래시가 안내한다. 쓰는 중에 점검이 걸리면 MyApp이 지금 화면 위에 안내한다.
  testWidgets('쓰는 중 원격 설정이 점검으로 바뀌면 지금 화면 위에 안내한다', (t) async {
    final source = FakeAppStatusSource();
    final container = await fakeAppContainer(
      server: await t.seedServer(profile: _profile),
      appStatusSource: source,
    );
    await t.bootApp(container);
    expect(find.byType(MainShell), findsOneWidget);

    source.updates.add(
      const AppInitialInfo(
        android: AppVersion(
          releaseVersion: 1,
          minimumAvailableVersion: 1,
          link: 'a',
        ),
        ios: AppVersion(
          releaseVersion: 1,
          minimumAvailableVersion: 1,
          link: 'i',
        ),
        serviceStatus: AppServiceStatus(
          available: false,
          noticeTitle: '점검 중이에요',
          noticeContent: '곧 돌아올게요',
        ),
      ),
    );
    await t.pump(); // 갱신 판정
    await t.pump(const Duration(milliseconds: 300)); // 대화상자 등장

    expect(find.text('점검 중이에요'), findsOneWidget);
    expect(find.byType(MainShell), findsOneWidget); // 화면은 그대로, 위에 안내
  });
}
