/// 백분율을 화면에 쓰는 방식. 음수는 금액([WonText])처럼 유니코드 마이너스 `−`를 쓴다: '18%'·'−20%'.
extension PercentText on int {
  String get percentText => this < 0 ? '−${-this}%' : '$this%';
}
