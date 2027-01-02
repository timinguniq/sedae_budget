import 'dart:async';

import 'package:flutter/widgets.dart';

/// 돌아온 뒤 기다리는 시간. 로그인하고 돌아왔으면 그 사이에 SDK가 토큰을 받아 답한다.
const _wait = Duration(seconds: 5);

/// 다른 앱(카카오톡·네이버)으로 넘어가 로그인하는 SDK의 [answer]를 기다린다.
///
/// iOS에서는 그 앱에서 로그인하지 않고 돌아오면 SDK가 영영 답하지 않는다. 그러면 로그인 화면이 계속 기다리므로,
/// 돌아온 뒤 [_wait] 동안 답이 없으면 그만둔 것으로 본다(null).
Future<T?> viaOtherApp<T>(Future<T?> answer) async {
  final abandoned = Completer<T?>();
  Timer? timer;
  final lifecycle = AppLifecycleListener(
    onHide: () => timer?.cancel(),
    onShow: () => timer = Timer(_wait, abandoned.complete),
  );
  try {
    return await Future.any([answer, abandoned.future]);
  } finally {
    timer?.cancel();
    lifecycle.dispose();
  }
}
