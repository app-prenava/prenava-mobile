import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../../wallet/data/datasources/wallet_remote_datasource.dart';
import '../../../wallet/data/models/wallet_model.dart';

final walletRemoteDatasourceProvider = Provider<WalletRemoteDatasource>((ref) {
  final dio = ref.watch(appDioProvider);
  return WalletRemoteDatasource(dio);
});

class WalletState {
  final double balance; // saldo aktif (balance_available)
  final double balancePending; // saldo escrow tertahan
  final double walletAd;
  final double walletDinkes;
  final bool isLoading;
  final bool isWithdrawing;
  final String? lastWithdrawalStatus;
  final String? errorMessage;
  final List<WalletWithdrawalModel> withdrawals;

  const WalletState({
    this.balance = 0.0,
    this.balancePending = 0.0,
    this.walletAd = 0.0,
    this.walletDinkes = 0.0,
    this.isLoading = false,
    this.isWithdrawing = false,
    this.lastWithdrawalStatus,
    this.errorMessage,
    this.withdrawals = const [],
  });

  WalletState copyWith({
    double? balance,
    double? balancePending,
    double? walletAd,
    double? walletDinkes,
    bool? isLoading,
    bool? isWithdrawing,
    String? lastWithdrawalStatus,
    String? errorMessage,
    List<WalletWithdrawalModel>? withdrawals,
  }) {
    return WalletState(
      balance: balance ?? this.balance,
      balancePending: balancePending ?? this.balancePending,
      walletAd: walletAd ?? this.walletAd,
      walletDinkes: walletDinkes ?? this.walletDinkes,
      isLoading: isLoading ?? this.isLoading,
      isWithdrawing: isWithdrawing ?? this.isWithdrawing,
      lastWithdrawalStatus: lastWithdrawalStatus ?? this.lastWithdrawalStatus,
      errorMessage: errorMessage ?? this.errorMessage,
      withdrawals: withdrawals ?? this.withdrawals,
    );
  }
}

class WalletNotifier extends Notifier<WalletState> {
  late final WalletRemoteDatasource _datasource;

  @override
  WalletState build() {
    _datasource = ref.watch(walletRemoteDatasourceProvider);
    Future.microtask(() => refreshBalance());
    return const WalletState();
  }

  Future<void> refreshBalance() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final balanceData = await _datasource.getWalletBalance();
      final withdrawalList = await _datasource.getMyWithdrawals();

      state = state.copyWith(
        isLoading: false,
        balance: balanceData.balanceAvailable,
        balancePending: balanceData.balancePending,
        walletAd: balanceData.walletAd,
        walletDinkes: balanceData.walletDinkes,
        withdrawals: withdrawalList,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  Future<bool> withdraw({
    required double amount,
    required String payoutChannel,
    required String accountNumber,
    required String accountName,
  }) async {
    state = state.copyWith(isWithdrawing: true, errorMessage: null, lastWithdrawalStatus: null);
    try {
      final res = await _datasource.requestPayout(
        amount: amount,
        payoutChannel: payoutChannel,
        accountNumber: accountNumber,
        accountName: accountName,
      );

      state = state.copyWith(
        isWithdrawing: false,
        balance: (state.balance - amount) >= 0 ? (state.balance - amount) : 0,
        lastWithdrawalStatus: 'Pengajuan penarikan dana ${res.withdrawalNumber} sebesar Rp ${amount.toInt()} berhasil dikirim.',
      );

      await refreshBalance();
      return true;
    } catch (e) {
      state = state.copyWith(
        isWithdrawing: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  void clearStatus() {
    state = state.copyWith(lastWithdrawalStatus: null, errorMessage: null);
  }
}

final walletProvider = NotifierProvider<WalletNotifier, WalletState>(() {
  return WalletNotifier();
});
