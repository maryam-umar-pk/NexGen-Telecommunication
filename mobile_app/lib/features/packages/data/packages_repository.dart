import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/error_mapper.dart';
import '../../../core/network/supabase_client.dart';
import '../domain/package_model.dart';

class PackagesRepository {
  PackagesRepository(this._supabase);

  final SupabaseClient _supabase;

  Future<List<PackageModel>> fetchPackages() async {
    try {
      final response = await _supabase
          .from('packages')
          .select('*, customers(id, deleted_at)')
          .isFilter('deleted_at', null)
          .order('monthly_price_pkr', ascending: true);

      final list = response as List<dynamic>;
      return list.map((json) {
        final map = Map<String, dynamic>.from(json as Map);
        var activeCount = 0;
        if (map['customers'] != null && map['customers'] is List) {
          final customers = map['customers'] as List;
          activeCount = customers.where((c) {
            if (c is Map) {
              return c['deleted_at'] == null;
            }
            return false;
          }).length;
        }
        map['active_subscriber_count'] = activeCount;
        return PackageModel.fromJson(map);
      }).toList();
    } catch (e) {
      throw ErrorMapper.map(e);
    }
  }

  Future<PackageModel> createPackage({
    required String name,
    required String speedLabel,
    required int monthlyPricePkr,
    String? description,
  }) async {
    try {
      final response = await _supabase
          .from('packages')
          .insert({
            'name': name,
            'speed_label': speedLabel,
            'monthly_price_pkr': monthlyPricePkr,
            'description': description,
            'is_archived': false,
          })
          .select()
          .single();

      return PackageModel.fromJson(response);
    } catch (e) {
      throw ErrorMapper.map(e);
    }
  }

  Future<PackageModel> updatePackage({
    required String id,
    required String name,
    required String speedLabel,
    required int monthlyPricePkr,
    String? description,
  }) async {
    try {
      final response = await _supabase
          .from('packages')
          .update({
            'name': name,
            'speed_label': speedLabel,
            'monthly_price_pkr': monthlyPricePkr,
            'description': description,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', id)
          .select()
          .single();

      return PackageModel.fromJson(response);
    } catch (e) {
      throw ErrorMapper.map(e);
    }
  }

  Future<void> setArchived(String id, bool isArchived) async {
    try {
      await _supabase
          .from('packages')
          .update({
            'is_archived': isArchived,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', id);
    } catch (e) {
      throw ErrorMapper.map(e);
    }
  }

  Future<void> deletePackage(String id) async {
    try {
      final customerResponse = await _supabase
          .from('customers')
          .select('id')
          .eq('package_id', id)
          .isFilter('deleted_at', null)
          .limit(1);

      final billResponse = await _supabase
          .from('bills')
          .select('id')
          .eq('package_id', id)
          .limit(1);

      final customers = customerResponse as List<dynamic>;
      final bills = billResponse as List<dynamic>;

      if (customers.isNotEmpty || bills.isNotEmpty) {
        throw const AppException(
          'Cannot delete a package that has active subscribers or billing history. Archive it instead.',
        );
      }

      await _supabase
          .from('packages')
          .update({
            'deleted_at': DateTime.now().toUtc().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', id);
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw ErrorMapper.map(e);
    }
  }
}

class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => message;
}

final packagesRepositoryProvider = Provider<PackagesRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return PackagesRepository(client);
});
