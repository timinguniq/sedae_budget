/// 앱이 붙는 서버 환경. local은 서버 대신 앱 안의 Stub이 답한다.
enum AppEnvironment {
  local(''),
  dev(''), // TODO: 서버 주소 확정 시 기입
  staging(''), // TODO: 서버 주소 확정 시 기입
  prod('https://sedae-budget-api.devjj.co.kr');

  const AppEnvironment(this.server);

  /// 서버 주소. local은 쓰지 않는다.
  final String server;

  /// 빌드할 때 지정한 환경(`--dart-define=env=local`). 지정하지 않았으면 prod다(debug 빌드도).
  static AppEnvironment get current =>
      parse(const String.fromEnvironment('env'));

  /// 환경 이름을 읽는다. 비었으면 prod이고, 모르는 이름이면 [StateError]로 멈춘다
  /// (잘못 적은 이름으로 Stub이 뜨는 대신 시작할 때 드러나게).
  static AppEnvironment parse(String name) {
    if (name.isEmpty) return prod;
    for (final env in values) {
      if (env.name == name) return env;
    }
    throw StateError(
      "env='$name'은 모르는 환경이에요. ${values.map((e) => e.name).join('·')} 중 하나로 지정해 주세요.",
    );
  }
}
