import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/theme/app_theme.dart';
import 'package:mobile_app/core/widgets/status_badge.dart';
import 'package:mobile_app/features/auth/presentation/login_screen.dart';
import 'package:mobile_app/features/auth/providers/auth_provider.dart';
import 'package:mobile_app/features/client_portal/data/client_repository.dart';
import 'package:mobile_app/features/client_portal/presentation/client_home_screen.dart';
import 'package:mobile_app/features/client_portal/providers/client_portal_provider.dart';
import 'package:mobile_app/features/customers/domain/customer_model.dart';
import 'package:mobile_app/features/customers/presentation/customers_directory_screen.dart';
import 'package:mobile_app/features/customers/providers/customers_provider.dart';
import 'package:mobile_app/features/packages/domain/package_model.dart';
import 'package:mobile_app/features/packages/providers/packages_provider.dart';

class FakeAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthUnauthenticated();

  @override
  Future<void> signIn({required String phoneOrEmail, required String pin}) async {
    state = AuthAuthenticated(
      userId: 'test-user',
      role: 'client',
      fullName: 'Test User',
      phoneOrEmail: phoneOrEmail,
    );
  }
}

class FakeClientPortalNotifier extends ClientPortalNotifier {
  FakeClientPortalNotifier(this._data);
  final ClientPortalData _data;

  @override
  Future<ClientPortalData> build() async => _data;
}

class FakeCustomersNotifier extends CustomersNotifier {
  FakeCustomersNotifier(this._customers);
  final List<CustomerModel> _customers;

  @override
  Future<List<CustomerModel>> build() async => _customers;
}

class _FakePackagesNotifier extends PackagesNotifier {
  _FakePackagesNotifier(this._packages);
  final List<PackageModel> _packages;

  @override
  Future<List<PackageModel>> build() async => _packages;
}

void main() {
  group('Group 1 — LoginScreen Validation & Role Toggle', () {
    testWidgets('empty submission shows validation messages', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(FakeAuthNotifier.new),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const LoginScreen(),
          ),
        ),
      );

      final signInButton = find.text('Sign In');
      expect(signInButton, findsOneWidget);
      await tester.tap(signInButton);
      await tester.pumpAndSettle();

      expect(find.text('Please enter phone number or email'), findsOneWidget);
      expect(find.text('Please enter your PIN'), findsOneWidget);
    });

    testWidgets('entering invalid phone/PIN format updates UI cleanly without overflow', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(FakeAuthNotifier.new),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const LoginScreen(),
          ),
        ),
      );

      final identifierField = find.byType(TextField).first;
      await tester.enterText(identifierField, 'abc');
      await tester.pumpAndSettle();

      final pinField = find.byType(TextField).last;
      await tester.enterText(pinField, '12');
      await tester.pumpAndSettle();

      final signInButton = find.text('Sign In');
      await tester.tap(signInButton);
      await tester.pumpAndSettle();

      expect(find.text('PIN must be exactly 4 digits'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Group 2 — StatusBadge Variants', () {
    testWidgets('renders all supported status badge variants correctly', (WidgetTester tester) async {
      final variants = [
        (StatusBadgeType.paid, 'Paid'),
        (StatusBadgeType.unpaid, 'Unpaid'),
        (StatusBadgeType.overdue, 'Overdue'),
        (StatusBadgeType.pendingVerification, 'Pending Verification'),
        (StatusBadgeType.active, 'Active'),
        (StatusBadgeType.suspended, 'Suspended'),
      ];

      for (final variant in variants) {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: Center(
                  child: StatusBadge(type: variant.$1),
                ),
              ),
            ),
          ),
        );

        expect(find.text(variant.$2), findsOneWidget);

        final element = tester.element(find.byType(StatusBadge));
        final renderBox = element.renderObject! as RenderBox;
        expect(renderBox.size.width, greaterThan(0));
        expect(renderBox.size.height, greaterThan(0));
      }
    });
  });

  group('Group 3 — ClientHomeScreen Locked States (Paid & Pending Verification)', () {
    testWidgets('client home screen hides Pay Now and shows receipt state when bill is paid', (WidgetTester tester) async {
      final mockData = ClientPortalData(
        profile: const ClientProfileSummary(
          id: 'cust-1',
          fullName: 'Test Client',
          phone: '03001234567',
          addressArea: 'Gulberg',
          connectionStatus: 'active',
          packageName: 'Standard',
          packageSpeedLabel: '20 Mbps',
          packageMonthlyPricePkr: 2000,
        ),
        bills: [
          ClientBillItem(
            id: 'bill-1',
            billingMonth: DateTime(2026, 11, 1),
            dueDate: DateTime(2026, 11, 10),
            amountPkr: 2000,
            status: 'paid',
            packageName: 'Standard',
            packageSpeedLabel: '20 Mbps',
          ),
        ],
        savedPaymentMethods: const [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clientPortalProvider.overrideWith(() => FakeClientPortalNotifier(mockData)),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ClientHomeScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Pay Now'), findsNothing);
      expect(find.text('Paid — View Receipt'), findsOneWidget);
    });

    testWidgets('client home screen hides Pay Now and shows Verification in Progress when bill is pending verification', (WidgetTester tester) async {
      final mockData = ClientPortalData(
        profile: const ClientProfileSummary(
          id: 'cust-1',
          fullName: 'Test Client',
          phone: '03001234567',
          addressArea: 'Gulberg',
          connectionStatus: 'active',
          packageName: 'Standard',
          packageSpeedLabel: '20 Mbps',
          packageMonthlyPricePkr: 2000,
        ),
        bills: [
          ClientBillItem(
            id: 'bill-1',
            billingMonth: DateTime(2026, 11, 1),
            dueDate: DateTime(2026, 11, 10),
            amountPkr: 2000,
            status: 'pending_verification',
            packageName: 'Standard',
            packageSpeedLabel: '20 Mbps',
          ),
        ],
        savedPaymentMethods: const [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clientPortalProvider.overrideWith(() => FakeClientPortalNotifier(mockData)),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ClientHomeScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Pay Now'), findsNothing);
      expect(find.text('Verification in Progress'), findsOneWidget);
    });
  });

  group('Group 4 — CustomersDirectoryScreen 600-Subscriber Search & Filtering Performance', () {
    testWidgets('renders 600 subscribers smoothly and filters correctly for Subscriber 599', (WidgetTester tester) async {
      final mockCustomers = List.generate(
        600,
        (index) => CustomerModel(
          id: 'cust-${index + 1}',
          fullName: 'Subscriber ${index + 1}',
          phone: '0300${(1000000 + index + 1).toString().substring(1)}',
          addressArea: 'Area ${(index % 5) + 1}',
          connectionStatus: index.isEven ? 'active' : 'suspended',
          packageName: 'Package ${(index % 3) + 1}',
          packageSpeedLabel: '${(index % 3 + 1) * 10} Mbps',
          packageId: 'pkg-${(index % 3) + 1}',
          billingDay: 1,
          createdAt: DateTime(2026, 11, 1),
          updatedAt: DateTime(2026, 11, 1),
          userId: index % 3 == 0 ? 'user-${index + 1}' : null,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            customersProvider.overrideWith(() => FakeCustomersNotifier(mockCustomers)),
            packagesProvider.overrideWith(() => _FakePackagesNotifier([])),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CustomersDirectoryScreen(),
          ),
        ),
      );

      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Showing 600 subscribers'), findsOneWidget);

      final searchField = find.byType(TextField);
      expect(searchField, findsOneWidget);

      await tester.enterText(searchField, 'Subscriber 599');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(find.text('Subscriber 599'), findsNWidgets(2));
      expect(find.text('Subscriber 1'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
