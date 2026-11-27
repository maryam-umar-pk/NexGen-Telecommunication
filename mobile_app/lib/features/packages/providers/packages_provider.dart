import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/packages_repository.dart';
import '../domain/package_model.dart';

class PackagesNotifier extends AsyncNotifier<List<PackageModel>> {
  @override
  Future<List<PackageModel>> build() async => _fetchPackages();

  Future<List<PackageModel>> _fetchPackages() async =>
      ref.read(packagesRepositoryProvider).fetchPackages();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchPackages);
  }

  Future<void> createPackage({
    required String name,
    required String speedLabel,
    required int monthlyPricePkr,
    String? description,
  }) async {
    final repository = ref.read(packagesRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repository.createPackage(
        name: name,
        speedLabel: speedLabel,
        monthlyPricePkr: monthlyPricePkr,
        description: description,
      );
      return await repository.fetchPackages();
    });
  }

  Future<void> updatePackage({
    required String id,
    required String name,
    required String speedLabel,
    required int monthlyPricePkr,
    String? description,
  }) async {
    final repository = ref.read(packagesRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repository.updatePackage(
        id: id,
        name: name,
        speedLabel: speedLabel,
        monthlyPricePkr: monthlyPricePkr,
        description: description,
      );
      return await repository.fetchPackages();
    });
  }

  Future<void> toggleArchive(PackageModel pkg) async {
    final repository = ref.read(packagesRepositoryProvider);
    final newArchivedState = !pkg.isArchived;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repository.setArchived(pkg.id, newArchivedState);
      return await repository.fetchPackages();
    });
  }

  Future<void> deletePackage(String id) async {
    final repository = ref.read(packagesRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repository.deletePackage(id);
      return await repository.fetchPackages();
    });
    if (state.hasError) {
      throw state.error!;
    }
  }

  List<PackageModel> get activePackages =>
      state.valueOrNull?.where((p) => !p.isArchived).toList() ?? [];

  List<PackageModel> get archivedPackages =>
      state.valueOrNull?.where((p) => p.isArchived).toList() ?? [];
}

final packagesProvider =
    AsyncNotifierProvider<PackagesNotifier, List<PackageModel>>(
  PackagesNotifier.new,
);
