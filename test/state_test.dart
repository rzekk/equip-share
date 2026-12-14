import 'package:equipshare/core/storage/local_storage.dart';
import 'package:equipshare/core/utils/equipment_csv.dart';
import 'package:equipshare/data/models/user_profile.dart';
import 'package:equipshare/data/mock_data.dart';
import 'package:equipshare/data/models/booking.dart';
import 'package:equipshare/data/models/equipment.dart';
import 'package:equipshare/data/repositories/booking_repository.dart';
import 'package:equipshare/data/repositories/equipment_repository.dart';
import 'package:equipshare/state/bookings_notifier.dart';
import 'package:equipshare/state/equipment_notifier.dart';
import 'package:equipshare/state/safe_notifier.dart';
import 'package:flutter_test/flutter_test.dart';

/// Дає потокам репозиторію доставити події (замість мережі — Stream у пам'яті).
Future<void> pump() => Future<void>.delayed(Duration.zero);

void main() {
  group('EquipmentNotifier', () {
    late InMemoryStorage storage;
    late InMemoryEquipmentRepository repository;
    late EquipmentNotifier notifier;

    setUp(() async {
      storage = InMemoryStorage();
      repository = InMemoryEquipmentRepository(MockData.equipment);
      notifier = EquipmentNotifier(repository: repository, storage: storage)
        ..bindUser('u1');
      await pump();
    });

    tearDown(() => notifier.dispose());

    test('підписується на потік після входу й відписується після виходу', () async {
      expect(notifier.status, LoadStatus.ready);
      expect(notifier.items, isNotEmpty);
      notifier.bindUser(null);
      expect(notifier.status, LoadStatus.idle);
      expect(notifier.items, isEmpty);
    });

    test('фільтр за категорією та пошук', () {
      notifier.setCategory('3D Printers');
      expect(notifier.visible.every((e) => e.category == '3D Printers'), isTrue);
      notifier.setQuery('apex');
      expect(notifier.visible.length, 1);
    });

    test('сортування «Name Z–A»', () {
      notifier.setSort(EquipmentSort.nameDesc);
      final titles = notifier.visible.map((e) => e.title.toLowerCase()).toList();
      final sorted = [...titles]..sort((a, b) => b.compareTo(a));
      expect(titles, sorted);
    });

    test('створення призначає автора, редагування й видалення оновлюють потік', () async {
      final item = Equipment(
        id: notifier.newId(),
        title: 'Test Device',
        category: 'Laptops & PCs',
        inventoryNumber: 'INV-999-X',
        status: EquipmentStatus.available,
      );
      await notifier.add(item);
      await pump();
      final created = notifier.byId(item.id)!;
      expect(created.ownerId, 'u1');
      expect(notifier.inventoryNumberTaken('inv-999-x'), isTrue);

      await notifier.update(created.copyWith(title: 'Renamed'));
      await pump();
      expect(notifier.byId(item.id)!.title, 'Renamed');

      await notifier.remove(item.id);
      await pump();
      expect(notifier.byId(item.id), isNull);
    });

    test('демонстраційні дані додаються з автором-поточним користувачем', () async {
      final empty = EquipmentNotifier(
        repository: InMemoryEquipmentRepository(),
        storage: InMemoryStorage(),
      )..bindUser('u2');
      await pump();
      expect(empty.items, isEmpty);
      await empty.seedDemoData();
      await pump();
      expect(empty.items.length, MockData.equipment.length);
      expect(empty.items.every((e) => e.ownerId == 'u2'), isTrue);
      empty.dispose();
    });

    test('категорія й сортування запам’ятовуються між запусками', () {
      notifier.setCategory('Lab Microscopes');
      notifier.setSort(EquipmentSort.availableFirst);
      final next = EquipmentNotifier(repository: repository, storage: storage);
      expect(next.category, 'Lab Microscopes');
      expect(next.sort, EquipmentSort.availableFirst);
      next.dispose();
    });
  });

  group('BookingsNotifier', () {
    final fixedNow = DateTime(2026, 11, 24, 12, 0);
    late InMemoryBookingRepository repository;
    late BookingsNotifier notifier;

    DateTime at(int dayOffset, int hour, [int minute = 0]) =>
        DateTime(2026, 11, 24 + dayOffset, hour, minute);

    setUp(() async {
      repository = InMemoryBookingRepository({'u1': MockData.seedBookings(fixedNow)});
      notifier = BookingsNotifier(repository: repository, clock: () => fixedNow)
        ..bindUser('u1');
      await pump();
    });

    tearDown(() => notifier.dispose());

    test('завантажує бронювання користувача з потоку', () {
      expect(notifier.status, LoadStatus.ready);
      expect(notifier.activeCount, 2);
      expect(notifier.history.length, 1);
      expect(notifier.cancelled.length, 1);
    });

    test('бронювання іншого користувача не видно', () async {
      final other = BookingsNotifier(repository: repository, clock: () => fixedNow)
        ..bindUser('u2');
      await pump();
      expect(other.all, isEmpty);
      other.dispose();
    });

    test('коротке бронювання підтверджується, довге потребує погодження', () async {
      Future<String?> book(DateTime s, DateTime e) => notifier.create(
            equipmentId: 'eq-4',
            equipmentTitle: 'Scope',
            location: 'Lab',
            category: 'Measurement Tools',
            start: s,
            end: e,
          );
      expect(await book(at(1, 9), at(1, 11)), isNull);
      expect(await book(at(2, 9), at(2, 13)), isNull);
      await pump();
      final created = notifier.all.where((b) => b.equipmentId == 'eq-4').toList()
        ..sort((a, b) => a.start.compareTo(b.start));
      expect(created[0].status, BookingStatus.confirmed);
      expect(created[1].status, BookingStatus.pending);
    });

    test('відхиляє минулий час, некоректний інтервал і перетин', () async {
      Future<String?> book(DateTime s, DateTime e) => notifier.create(
            equipmentId: 'eq-2',
            equipmentTitle: 'Zeiss',
            location: 'Lab',
            category: 'Lab Microscopes',
            start: s,
            end: e,
          );
      expect(await book(at(-1, 9), at(-1, 10)), isNotNull);
      expect(await book(at(1, 10), at(1, 9)), isNotNull);
      // Seed-бронювання EQ-849-Z: післязавтра 09:30–11:30.
      expect(await book(at(2, 10), at(2, 12)), isNotNull);
      expect(await book(at(2, 12), at(2, 13)), isNull);
    });

    test('скасування переносить бронювання у «Cancelled»', () async {
      final id = notifier.active.first.id;
      expect(await notifier.cancel(id), isNull);
      await pump();
      expect(notifier.byId(id)!.status, BookingStatus.cancelled);
      expect(notifier.cancelled.length, 2);
    });

    test('не можна змінити бронювання менше ніж за 2 години до початку', () async {
      final soon = Booking(
        id: 'EQ-000-S',
        equipmentId: 'eq-1',
        equipmentTitle: 'Soon',
        location: 'Lab',
        category: '3D Printers',
        start: fixedNow.add(const Duration(hours: 1)),
        end: fixedNow.add(const Duration(hours: 2)),
        status: BookingStatus.confirmed,
      );
      await repository.save('u1', soon);
      await pump();
      expect(await notifier.cancel('EQ-000-S'), isNotNull);
    });
  });

  group('Допоміжні моделі', () {
    test('CSV-експорт екранує лапки та містить заголовок', () {
      final csv = equipmentToCsv([
        const Equipment(
          id: 'a',
          title: 'Scope "X"',
          category: '3D Printers',
          inventoryNumber: 'INV-1',
          status: EquipmentStatus.available,
        ),
      ]);
      final lines = csv.split('\n');
      expect(lines.first, startsWith('id,title'));
      expect(lines[1], contains('"Scope ""X"""'));
    });

    test('роль за замовчуванням — user, admin визначається полем role', () {
      expect(UserProfile.fromMap(const {}).isAdmin, isFalse);
      expect(UserProfile.fromMap(const {'role': 'admin'}).isAdmin, isTrue);
    });
  });
}
