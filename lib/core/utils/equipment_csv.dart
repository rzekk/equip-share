import '../../data/models/equipment.dart';

/// Формує CSV зі списком обладнання (для експорту переліку, ФВ-51).
String equipmentToCsv(List<Equipment> items) {
  String cell(String v) => '"${v.replaceAll('"', '""')}"';
  final rows = <String>[
    'id,title,category,inventoryNumber,status,location,maxHoldHours',
    for (final e in items)
      [
        cell(e.id),
        cell(e.title),
        cell(e.category),
        cell(e.inventoryNumber),
        cell(e.status.label),
        cell(e.location),
        '${e.maxHoldHours}',
      ].join(','),
  ];
  return rows.join('\n');
}
