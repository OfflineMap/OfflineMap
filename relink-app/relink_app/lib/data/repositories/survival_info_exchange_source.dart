import '../models/nearby_survival_item.dart';

abstract class SurvivalInfoExchangeSource {
  Future<List<SurvivalInfoItem>> loadLocalItems();

  Future<void> mergeRemoteItems(List<SurvivalInfoItem> items);
}

class InMemorySurvivalInfoExchangeSource implements SurvivalInfoExchangeSource {
  InMemorySurvivalInfoExchangeSource({Iterable<SurvivalInfoItem>? seedItems})
    : _items = {for (final item in seedItems ?? _demoItems()) item.id: item};

  final Map<String, SurvivalInfoItem> _items;

  @override
  Future<List<SurvivalInfoItem>> loadLocalItems() async =>
      List.unmodifiable(_items.values);

  @override
  Future<void> mergeRemoteItems(List<SurvivalInfoItem> items) async {
    for (final item in items) {
      final current = _items[item.id];
      if (current == null || item.updatedAt.isAfter(current.updatedAt)) {
        _items[item.id] = item;
      }
    }
  }

  static List<SurvivalInfoItem> _demoItems() {
    final now = DateTime.now().toUtc();
    const sourceDeviceId = 'demo-local';
    return [
      SurvivalInfoItem(
        id: 'demo-sos',
        type: SurvivalInfoType.rescueRequest,
        title: '구조 요청',
        description: '도움이 필요한 사용자가 있습니다.',
        updatedAt: now,
        sourceDeviceId: sourceDeviceId,
      ),
      SurvivalInfoItem(
        id: 'demo-water',
        type: SurvivalInfoType.water,
        title: '식수 위치',
        description: '근처에서 확보한 식수 정보입니다.',
        updatedAt: now,
        sourceDeviceId: sourceDeviceId,
      ),
      SurvivalInfoItem(
        id: 'demo-food',
        type: SurvivalInfoType.food,
        title: '식량 위치',
        description: '공유 가능한 식량 정보입니다.',
        updatedAt: now,
        sourceDeviceId: sourceDeviceId,
      ),
      SurvivalInfoItem(
        id: 'demo-medicine',
        type: SurvivalInfoType.medicine,
        title: '의약품',
        description: '응급 처치에 사용할 수 있는 의약품 정보입니다.',
        updatedAt: now,
        sourceDeviceId: sourceDeviceId,
      ),
      SurvivalInfoItem(
        id: 'demo-danger',
        type: SurvivalInfoType.danger,
        title: '위험 지역',
        description: '접근을 피해야 하는 위험 지역 정보입니다.',
        updatedAt: now,
        sourceDeviceId: sourceDeviceId,
      ),
      SurvivalInfoItem(
        id: 'demo-shelter',
        type: SurvivalInfoType.shelter,
        title: '대피소',
        description: '임시 대피 가능한 위치 정보입니다.',
        updatedAt: now,
        sourceDeviceId: sourceDeviceId,
      ),
    ];
  }
}
