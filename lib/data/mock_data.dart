/// Hardcoded-дані каталогу (Cloud Firestore для обладнання буде підключено в наступних роботах).
/// Дані користувача тепер надає Firebase Authentication.

enum EquipmentStatus { available, inUse }

class EquipmentItem {
  const EquipmentItem({
    required this.title,
    required this.category,
    required this.inventoryNumber,
    required this.status,
    this.maxHold = '24 Hours Max',
  });

  final String title;
  final String category;
  final String inventoryNumber;
  final EquipmentStatus status;
  final String maxHold;
}

abstract final class MockData {
  static const List<String> categories = [
    'All',
    'Laptops & PCs',
    'Lab Microscopes',
    '3D Printers',
    'Measurement Tools',
  ];

  static const List<EquipmentItem> equipment = [
    EquipmentItem(title: 'Apex 3D Bio-Printer', category: '3D Printers', inventoryNumber: 'INV-209-A', status: EquipmentStatus.available),
    EquipmentItem(title: 'Zeiss Axio Lab Microscope', category: 'Lab Microscopes', inventoryNumber: 'INV-042-Z', status: EquipmentStatus.available),
    EquipmentItem(title: 'ThinkPad P16 Gen 2 Workstation', category: 'Laptops & PCs', inventoryNumber: 'INV-187-T', status: EquipmentStatus.inUse),
    EquipmentItem(title: 'Fluke 190 Series Oscilloscope', category: 'Measurement Tools', inventoryNumber: 'INV-833-F', status: EquipmentStatus.available),
    EquipmentItem(title: 'Formlabs Form 3B+ Printer', category: '3D Printers', inventoryNumber: 'INV-902-L', status: EquipmentStatus.inUse),
    EquipmentItem(title: 'Olympus CX23 Microscope', category: 'Lab Microscopes', inventoryNumber: 'INV-055-O', status: EquipmentStatus.available),
  ];
}
