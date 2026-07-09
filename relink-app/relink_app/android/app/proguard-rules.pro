# R8이 리플렉션으로 생성되는 ML Kit 등록 클래스의 기본 생성자를 제거하면
# mobile_scanner(바코드 스캔) 초기화가 NPE로 실패한다. 관련 클래스를 보존한다.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.vision.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_barcode.** { *; }
-keep class com.google.android.gms.internal.mlkit_common.** { *; }
