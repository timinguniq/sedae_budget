import 'dart:async';
import 'dart:io';
import 'dart:ui';

/// 모든 테스트 파일에 앞서 앱 글꼴을 올린다. 올리지 않으면 글자가 모두 정사각형인 테스트 글꼴로 그려져,
/// 앱에는 없는 넘침이 생기거나 앱에 있는 넘침이 가려진다.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  for (final file in Directory(
    'asset/font',
  ).listSync().whereType<File>().where((f) => f.path.endsWith('.otf'))) {
    await loadFontFromList(file.readAsBytesSync(), fontFamily: 'Pretendard');
  }
  await testMain();
}
