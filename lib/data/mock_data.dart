import 'models/booking.dart';
import 'models/equipment.dart';

/// Початкові (hardcoded) дані. Під час першого запуску їх записує в локальне
/// сховище репозиторій; далі застосунок працює вже зі збереженими даними.
abstract final class MockData {
  static const String allCategories = 'All';

  /// Категорії для фільтра каталогу (разом із «All»).
  static const List<String> categories = [
    allCategories,
    'Laptops & PCs',
    'Lab Microscopes',
    '3D Printers',
    'Measurement Tools',
  ];

  /// Категорії для форми створення/редагування (без «All»).
  static List<String> get formCategories => categories.sublist(1);

  static const List<Equipment> equipment = [
    Equipment(
      id: 'eq-1',
      title: 'Apex 3D Bio-Printer',
      category: '3D Printers',
      inventoryNumber: 'INV-209-A',
      status: EquipmentStatus.available,
      location: 'Fabrication Lab · Room 102',
      description: 'Біопринтер для друку тканинних каркасів із двома екструдерами '
          'та підігрівом платформи.',
    ),
    Equipment(
      id: 'eq-2',
      title: 'Zeiss Axio Lab Microscope',
      category: 'Lab Microscopes',
      inventoryNumber: 'INV-042-Z',
      status: EquipmentStatus.available,
      location: 'Imaging Core · Lab 3.214',
      description: 'Мікроскоп для світлопольної та флуоресцентної мікроскопії '
          'з автоматичним захопленням зображень.',
    ),
    Equipment(
      id: 'eq-3',
      title: 'ThinkPad P16 Gen 2 Workstation',
      category: 'Laptops & PCs',
      inventoryNumber: 'INV-187-T',
      status: EquipmentStatus.inUse,
      location: 'Laptops & PCs · Mobile Unit 4',
      description: 'Мобільна робоча станція для обробки зображень і моделювання.',
      maxHoldHours: 48,
    ),
    Equipment(
      id: 'eq-4',
      title: 'Fluke 190 Series Oscilloscope',
      category: 'Measurement Tools',
      inventoryNumber: 'INV-833-F',
      status: EquipmentStatus.available,
      location: 'Electronics Lab · Bench 7',
      description: 'Портативний осцилограф для діагностики електронних схем.',
      maxHoldHours: 12,
    ),
    Equipment(
      id: 'eq-5',
      title: 'Formlabs Form 3B+ Printer',
      category: '3D Printers',
      inventoryNumber: 'INV-902-L',
      status: EquipmentStatus.inUse,
      location: 'Fabrication Lab · Room 104',
      description: 'Смоляний SLA-принтер для високоточних прототипів.',
    ),
    Equipment(
      id: 'eq-6',
      title: 'Olympus CX23 Microscope',
      category: 'Lab Microscopes',
      inventoryNumber: 'INV-055-O',
      status: EquipmentStatus.maintenance,
      location: 'Imaging Core · Lab 3.110',
      description: 'Навчальний біологічний мікроскоп. Зараз на обслуговуванні.',
    ),
  ];

  /// Початкові бронювання нового користувача. Дати відраховуються від [now],
  /// щоб демонстраційні дані ніколи не «застарівали».
  static List<Booking> seedBookings(DateTime now) {
    DateTime at(int dayOffset, int hour, int minute) {
      final d = now.add(Duration(days: dayOffset));
      return DateTime(d.year, d.month, d.day, hour, minute);
    }

    return [
      Booking(
        id: 'EQ-849-Z',
        equipmentId: 'eq-2',
        equipmentTitle: 'Zeiss Axio Lab Microscope',
        location: 'Imaging Core · Lab 3.214',
        category: 'Lab Microscopes',
        start: at(2, 9, 30),
        end: at(2, 11, 30),
        status: BookingStatus.confirmed,
        notes: 'Fluorescence imaging of fixed tissue sections.',
      ),
      Booking(
        id: 'EQ-302-A',
        equipmentId: 'eq-1',
        equipmentTitle: 'Apex 3D Bio-Printer',
        location: 'Fabrication Lab · Room 102',
        category: '3D Printers',
        start: at(4, 13, 0),
        end: at(4, 16, 0),
        status: BookingStatus.pending,
        notes: 'Printing scaffold prototypes.',
      ),
      Booking(
        id: 'EQ-105-T',
        equipmentId: 'eq-3',
        equipmentTitle: 'ThinkPad P16 Gen 2 Workstation',
        location: 'Laptops & PCs · Mobile Unit 4',
        category: 'Laptops & PCs',
        start: at(-3, 10, 0),
        end: at(-3, 17, 0),
        status: BookingStatus.completed,
      ),
      Booking(
        id: 'EQ-731-F',
        equipmentId: 'eq-4',
        equipmentTitle: 'Fluke 190 Series Oscilloscope',
        location: 'Electronics Lab · Bench 7',
        category: 'Measurement Tools',
        start: at(-6, 14, 0),
        end: at(-6, 16, 0),
        status: BookingStatus.cancelled,
      ),
    ];
  }
}
