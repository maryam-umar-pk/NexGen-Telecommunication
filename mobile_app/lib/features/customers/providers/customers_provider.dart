import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/customers_repository.dart';
import '../domain/customer_model.dart';

class CustomersNotifier extends AsyncNotifier<List<CustomerModel>> {
  @override
  Future<List<CustomerModel>> build() async => _fetchCustomers();

  Future<List<CustomerModel>> _fetchCustomers() async =>
      ref.read(customersRepositoryProvider).fetchCustomers();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchCustomers);
  }

  Future<void> createCashCustomer({
    required String fullName,
    required String phone,
    required String packageId,
    required String addressArea,
    String? email,
    String? cnic,
    String connectionStatus = 'active',
    int billingDay = 5,
    String? notes,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(customersRepositoryProvider).createCashCustomer(
            fullName: fullName,
            phone: phone,
            packageId: packageId,
            addressArea: addressArea,
            email: email,
            cnic: cnic,
            connectionStatus: connectionStatus,
            billingDay: billingDay,
            notes: notes,
          );
      return _fetchCustomers();
    });
  }

  Future<void> createAppCustomer({
    required String fullName,
    required String phone,
    required String pin,
    required String packageId,
    required String addressArea,
    String? email,
    String? cnic,
    String connectionStatus = 'active',
    int billingDay = 5,
    String? notes,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(customersRepositoryProvider).createAppCustomer(
            fullName: fullName,
            phone: phone,
            pin: pin,
            packageId: packageId,
            addressArea: addressArea,
            email: email,
            cnic: cnic,
            connectionStatus: connectionStatus,
            billingDay: billingDay,
            notes: notes,
          );
      return _fetchCustomers();
    });
  }

  Future<void> updateCustomer({
    required String id,
    required String fullName,
    required String phone,
    String? packageId,
    required String addressArea,
    String? email,
    String? cnic,
    required String connectionStatus,
    required int billingDay,
    String? notes,
    String? appAccessAction,
    String? pin,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(customersRepositoryProvider);
      await repo.updateCustomer(
        id: id,
        fullName: fullName,
        phone: phone,
        packageId: packageId,
        addressArea: addressArea,
        email: email,
        cnic: cnic,
        connectionStatus: connectionStatus,
        billingDay: billingDay,
        notes: notes,
      );
      if (appAccessAction != null) {
        await repo.manageAppAccess(
          customerId: id,
          action: appAccessAction,
          pin: pin,
        );
      }
      return _fetchCustomers();
    });
  }

  Future<void> updateStatus(String id, String status) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(customersRepositoryProvider).updateStatus(id, status);
      return _fetchCustomers();
    });
  }

  Future<void> updateConnectionStatus({
    required String customerId,
    required String status,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(customersRepositoryProvider)
          .updateConnectionStatus(customerId: customerId, status: status);
      return _fetchCustomers();
    });
  }
}

final customersProvider =
    AsyncNotifierProvider<CustomersNotifier, List<CustomerModel>>(
  CustomersNotifier.new,
);

final customerSearchQueryProvider = StateProvider<String>((ref) => '');

final customerStatusFilterProvider = StateProvider<String>((ref) => 'all');

final customerPackageFilterProvider = StateProvider<String?>((ref) => null);

final filteredCustomersProvider = Provider<List<CustomerModel>>((ref) {
  final customersAsync = ref.watch(customersProvider);
  final searchQuery = ref.watch(customerSearchQueryProvider).trim().toLowerCase();
  final statusFilter = ref.watch(customerStatusFilterProvider);
  final packageFilter = ref.watch(customerPackageFilterProvider);

  final customers = customersAsync.valueOrNull ?? [];

  return customers.where((customer) {
    if (statusFilter != 'all' && customer.connectionStatus != statusFilter) {
      return false;
    }

    if (packageFilter != null && customer.packageId != packageFilter) {
      return false;
    }

    if (searchQuery.isNotEmpty) {
      final nameMatch = customer.fullName.toLowerCase().contains(searchQuery);
      final phoneMatch = customer.phone.toLowerCase().contains(searchQuery);
      final addressMatch = customer.addressArea.toLowerCase().contains(searchQuery);
      if (!nameMatch && !phoneMatch && !addressMatch) {
        return false;
      }
    }

    return true;
  }).toList();
});