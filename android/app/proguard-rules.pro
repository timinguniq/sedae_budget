# 네이버 로그인 SDK 5.12.0은 자기 규칙에 이것을 넣지 않아, R8이 줄이면 실행 중에 실패한다.
-keep class com.navercorp.nid.** { *; }

# 광고 SDK가 쓰는 Room 2.2.5와 WorkManager 2.7의 규칙에는 생성자가 없다. AGP 9부터 R8은 적지 않은 생성자를 지우고,
# 그러면 앱이 켜지자마자 죽는다(WorkDatabase를 만들지 못함).
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class * extends androidx.work.InputMerger { <init>(); }
