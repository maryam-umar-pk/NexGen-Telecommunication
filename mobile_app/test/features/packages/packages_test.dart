import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/packages/domain/package_model.dart';
import 'package:mobile_app/features/packages/presentation/packages_screen.dart';
import 'package:mobile_app/features/packages/providers/packages_provider.dart';

class _FakePackagesNotifier extends PackagesNotifier {
  _FakePackagesNotifier(this.initialPackages);
  final List<PackageModel> initialPackages;

  @override
  Future<List<PackageModel>> build() async => initialPackages;
}

void main() {
  group('PackageModel Unit Tests', () {
    test('fromJson correctly parses package data and active subscriber count', () {
      final json = {
        'id': 'pkg-123',
        'name': 'Fiber 20Mbps',
        'speed_label': '20 Mbps',
        'monthly_price_pkr': 2500,
        'description': 'High speed fiber internet',
        'is_archived': false,
        'created_at': '2026-01-01T00:00:00.000Z',
        'updated_at': '2026-01-01T00:00:00.000Z',
        'active_subscriber_count': 15,
      };

      final package = PackageModel.fromJson(json);

      expect(package.id, 'pkg-123');
      expect(package.name, 'Fiber 20Mbps');
      expect(package.speedLabel, '20 Mbps');
      expect(package.monthlyPricePkr, 2500);
      expect(package.description, 'High speed fiber internet');
      expect(package.isArchived, false);
      expect(package.activeSubscriberCount, 15);
    });

    test('copyWith correctly updates fields', () {
      final package = PackageModel(
        id: 'pkg-1',
        name: 'Basic',
        speedLabel: '10 Mbps',
        monthlyPricePkr: 1500,
        isArchived: false,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      final updated = package.copyWith(
        name: 'Super Basic',
        monthlyPricePkr: 1800,
        isArchived: true,
      );

      expect(updated.id, 'pkg-1');
      expect(updated.name, 'Super Basic');
      expect(updated.speedLabel, '10 Mbps');
      expect(updated.monthlyPricePkr, 1800);
      expect(updated.isArchived, true);
    });

    test('filtering active vs archived packages works correctly', () {
      final p1 = PackageModel(
        id: '1',
        name: 'Active Pkg',
        speedLabel: '10 Mbps',
        monthlyPricePkr: 1000,
        isArchived: false,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );
      final p2 = PackageModel(
        id: '2',
        name: 'Archived Pkg',
        speedLabel: '5 Mbps',
        monthlyPricePkr: 500,
        isArchived: true,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      final packages = [p1, p2];
      final active = packages.where((p) => !p.isArchived).toList();
      final archived = packages.where((p) => p.isArchived).toList();

      expect(active.length, 1);
      expect(active.first.name, 'Active Pkg');
      expect(archived.length, 1);
      expect(archived.first.name, 'Archived Pkg');
    });
  });

  group('PackagesScreen Widget Tests', () {
    testWidgets('renders PackagesScreen with active and archived packages', (tester) async {
      final p1 = PackageModel(
        id: '1',
        name: 'Fiber 50Mbps',
        speedLabel: '50 Mbps',
        monthlyPricePkr: 3000,
        isArchived: false,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        activeSubscriberCount: 25,
      );
      final p2 = PackageModel(
        id: '2',
        name: 'Old DSL 4Mbps',
        speedLabel: '4 Mbps',
        monthlyPricePkr: 1000,
        isArchived: true,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        activeSubscriberCount: 0,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            packagesProvider.overrideWith(() => _FakePackagesNotifier([p1, p2])),
          ],
          child: const MaterialApp(
            home: PackagesScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Internet Packages'), findsOneWidget);
      expect(find.text('Fiber 50Mbps'), findsOneWidget);
      expect(find.text('50 Mbps'), findsOneWidget);
      expect(find.text('Rs. 3000/mo'), findsOneWidget);
      expect(find.text('25 active'), findsOneWidget);

      // Tap Archived tab
      await tester.tap(find.text('Archived'));
      await tester.pumpAndSettle();

      expect(find.text('Old DSL 4Mbps'), findsOneWidget);
      expect(find.text('4 Mbps'), findsOneWidget);
      expect(find.text('Rs. 1000/mo'), findsOneWidget);
    });
  });
}
