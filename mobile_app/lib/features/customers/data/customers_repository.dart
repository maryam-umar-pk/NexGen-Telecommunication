import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/network/error_mapper.dart';
import '../../../core/network/supabase_client.dart';
import '../domain/customer_model.dart';

class CustomersRepository {
  CustomersRepository(this._client);

  final SupabaseClient _client;

  Future<List<CustomerModel>> fetchCustomers() async {
    try {
      final response = await _client
          .from('customers')
          .select('*, packages(name, speed_label, monthly_price_pkr)')
          .isFilter('deleted_at', null)
          .order('full_name', ascending: true)
          .limit(1000);

      final list = response as List<dynamic>;
      return list
          .map((e) => CustomerModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ErrorMapper.map(e);
    }
  }

  Future<CustomerModel> createCashCustomer({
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
    try {
      final response = await _client
          .from('customers')
          .insert({
            'full_name': fullName,
            'phone': phone,
            'package_id': packageId,
            'address_area': addressArea,
            'email': email,
            'cnic': cnic,
            'connection_status': connectionStatus,
            'billing_day': billingDay,
            'notes': notes,
            'auth_user_id': null,
          })
          .select('*, packages(name, speed_label, monthly_price_pkr)')
          .single();

      return CustomerModel.fromJson(response);
    } catch (e) {
      if (e is PostgrestException && e.message.isNotEmpty) {
        throw e.message;
      }
      throw ErrorMapper.map(e);
    }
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
    try {
      await _client.functions.invoke(
        'create-client-user',
        body: {
          'action': 'create',
          'full_name': fullName,
          'phone': phone,
          'pin': pin,
          'package_id': packageId,
          'address_area': addressArea,
          if (email != null && email.isNotEmpty) 'email': email,
          if (cnic != null && cnic.isNotEmpty) 'cnic': cnic,
          'connection_status': connectionStatus,
          'billing_day': billingDay,
          if (notes != null && notes.isNotEmpty) 'notes': notes,
        },
      );
    } catch (e) {
      _rethrowFunctionError(e);
    }
  }

  Future<void> manageAppAccess({
    required String customerId,
    required String action,
    String? pin,
  }) async {
    try {
      await _client.functions.invoke(
        'create-client-user',
        body: {
          'action': action,
          'customer_id': customerId,
          if (pin != null && pin.isNotEmpty) 'pin': pin,
        },
      );
    } catch (e) {
      _rethrowFunctionError(e);
    }
  }

  Never _rethrowFunctionError(Object e) {
    if (e is FunctionException) {
      final details = e.details;
      if (details is Map && details['error'] != null) {
        final err = details['error'];
        if (err is Map && err['message'] != null) {
          throw err['message'].toString();
        }
        throw err.toString();
      }
      throw Exception(
          e.details?.toString() ?? e.reasonPhrase ?? 'Operation failed');
    }
    if (e is Exception) {
      final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      if (msg.isNotEmpty) {
        throw msg;
      }
    }
    throw ErrorMapper.map(e);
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
  }) async {
    try {
      final payload = <String, dynamic>{
        'full_name': fullName,
        'phone': phone,
        'address_area': addressArea,
        'email': email,
        'cnic': cnic,
        'connection_status': connectionStatus,
        'billing_day': billingDay,
        'notes': notes,
      };
      if (packageId != null) {
        payload['package_id'] = packageId;
      }

      await _client.from('customers').update(payload).eq('id', id);
    } catch (e) {
      if (e is PostgrestException && e.message.isNotEmpty) {
        throw e.message;
      }
      throw ErrorMapper.map(e);
    }
  }

  Future<void> updateStatus(String id, String status) async {
    try {
      await _client
          .from('customers')
          .update({'connection_status': status})
          .eq('id', id);
    } catch (e) {
      if (e is PostgrestException && e.message.isNotEmpty) {
        throw e.message;
      }
      throw ErrorMapper.map(e);
    }
  }

  Future<void> updateConnectionStatus({
    required String customerId,
    required String status,
  }) async {
    try {
      await _client
          .from('customers')
          .update({'connection_status': status})
          .eq('id', customerId);
    } catch (e) {
      if (e is PostgrestException && e.message.isNotEmpty) {
        throw e.message;
      }
      throw ErrorMapper.map(e);
    }
  }
}

final customersRepositoryProvider = Provider<CustomersRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return CustomersRepository(client);
});