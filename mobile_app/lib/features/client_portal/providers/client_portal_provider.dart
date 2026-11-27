import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/image_compressor.dart';
import '../../admin_dashboard/providers/dashboard_provider.dart';
import '../../billing/providers/billing_provider.dart';
import '../data/client_repository.dart';

class ClientPortalNotifier extends AsyncNotifier<ClientPortalData> {
  @override
  Future<ClientPortalData> build() async {
    final repo = ref.read(clientRepositoryProvider);
    return repo.fetchPortalData();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(clientRepositoryProvider);
      return repo.fetchPortalData();
    });
  }

  Future<void> refreshData() => refresh();

  Future<void> payViaSimulatedCheckout({
    required String billId,
    required String method,
    String? transactionRef,
  }) async {
    final repo = ref.read(clientRepositoryProvider);
    await repo.submitSimulatedCheckout(
      billId: billId,
      method: method,
      transactionRef: transactionRef,
    );
    ref.invalidate(billingProvider);
    ref.invalidate(dashboardProvider);
    await refresh();
  }

  Future<void> submitScreenshotProof({
    required String billId,
    required String method,
    required String screenshotUrl,
    String? transactionRef,
  }) async {
    final repo = ref.read(clientRepositoryProvider);
    await repo.submitPaymentProof(
      billId: billId,
      method: method,
      screenshotUrl: screenshotUrl,
      transactionRef: transactionRef,
    );
    await refresh();
  }

  Future<void> uploadAndSubmitProof({
    required String billId,
    required String method,
    required File imageFile,
    String? transactionRef,
  }) async {
    final repo = ref.read(clientRepositoryProvider);
    final customerId = state.value?.profile.id ?? '';
    
    final compressedFile = await ImageCompressor.compressProofImage(imageFile);
    final storagePath = await repo.uploadPaymentProofImage(
      file: compressedFile,
      customerId: customerId,
      billId: billId,
    );
    
    await repo.submitPaymentProof(
      billId: billId,
      method: method,
      screenshotUrl: storagePath,
      transactionRef: transactionRef,
    );
    
    ref.invalidate(billingProvider);
    ref.invalidate(pendingVerificationsProvider);
    ref.invalidate(dashboardProvider);
    await refresh();
  }

  Future<void> addSavedMethod({
    required String customerId,
    required String methodType,
    required String accountTitle,
    required String accountNumberMasked,
    bool? isDefault,
  }) async {
    final repo = ref.read(clientRepositoryProvider);
    await repo.addSavedPaymentMethod(
      customerId: customerId,
      methodType: methodType,
      accountTitle: accountTitle,
      accountNumberMasked: accountNumberMasked,
    );
    await refresh();
  }

  Future<void> editSavedMethod({
    required String id,
    required String methodType,
    required String accountTitle,
    required String accountNumberMasked,
  }) async {
    final repo = ref.read(clientRepositoryProvider);
    await repo.updateSavedPaymentMethod(
      id: id,
      methodType: methodType,
      accountTitle: accountTitle,
      accountNumberMasked: accountNumberMasked,
    );
    await refresh();
  }

  Future<void> removeSavedMethod(String id) async {
    final repo = ref.read(clientRepositoryProvider);
    await repo.deleteSavedPaymentMethod(id);
    await refresh();
  }
}

final clientPortalProvider =
    AsyncNotifierProvider<ClientPortalNotifier, ClientPortalData>(
  ClientPortalNotifier.new,
);
