import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// 네이티브 뷰를 만드는 iOS 쪽을 대신한다. 위젯 테스트에는 iOS가 없어 그냥 두면 만들 때 실패한다.
class FakePlatformViews {
  FakePlatformViews._();

  /// 이 테스트 동안 만들어진 뷰를 기록한다. 테스트가 끝나면 걷는다.
  factory FakePlatformViews.install() {
    final views = FakePlatformViews._();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method == 'create') {
        final args = call.arguments as Map<Object?, Object?>;
        final params = args['params'] as Uint8List;
        views.created.add((
          viewType: args['viewType']! as String,
          params:
              const StandardMessageCodec().decodeMessage(
                    ByteData.sublistView(params),
                  )
                  as Map<Object?, Object?>,
        ));
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        SystemChannels.platform_views,
        null,
      ),
    );
    return views;
  }

  final created = <({String viewType, Map<Object?, Object?> params})>[];
}
