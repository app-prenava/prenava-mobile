class WalletBalanceModel {
  final int walletId;
  final double balanceAvailable;
  final double balancePending;
  final double walletAd;
  final double walletDinkes;
  final List<WalletWithdrawalModel> recentWithdrawals;

  const WalletBalanceModel({
    required this.walletId,
    required this.balanceAvailable,
    required this.balancePending,
    required this.walletAd,
    required this.walletDinkes,
    this.recentWithdrawals = const [],
  });

  factory WalletBalanceModel.fromJson(Map<String, dynamic> json) {
    return WalletBalanceModel(
      walletId: (json['wallet_id'] is int)
          ? json['wallet_id'] as int
          : int.tryParse(json['wallet_id']?.toString() ?? '0') ?? 0,
      balanceAvailable: (json['balance_available'] is num)
          ? (json['balance_available'] as num).toDouble()
          : double.tryParse(json['balance_available']?.toString() ?? '0') ?? 0.0,
      balancePending: (json['balance_pending'] is num)
          ? (json['balance_pending'] as num).toDouble()
          : double.tryParse(json['balance_pending']?.toString() ?? '0') ?? 0.0,
      walletAd: (json['wallet_ad'] is num)
          ? (json['wallet_ad'] as num).toDouble()
          : double.tryParse(json['wallet_ad']?.toString() ?? '0') ?? 0.0,
      walletDinkes: (json['wallet_dinkes'] is num)
          ? (json['wallet_dinkes'] as num).toDouble()
          : double.tryParse(json['wallet_dinkes']?.toString() ?? '0') ?? 0.0,
      recentWithdrawals: (json['recent_withdrawals'] as List?)
              ?.map((item) => WalletWithdrawalModel.fromJson(item as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}

class WalletWithdrawalModel {
  final int id;
  final String withdrawalNumber;
  final double amount;
  final double fee;
  final double netAmount;
  final String payoutChannel;
  final String accountNumber;
  final String accountName;
  final String status;
  final String? createdAt;
  final String? processedAt;
  final String? adminNotes;

  const WalletWithdrawalModel({
    required this.id,
    required this.withdrawalNumber,
    required this.amount,
    required this.fee,
    required this.netAmount,
    required this.payoutChannel,
    required this.accountNumber,
    required this.accountName,
    required this.status,
    this.createdAt,
    this.processedAt,
    this.adminNotes,
  });

  factory WalletWithdrawalModel.fromJson(Map<String, dynamic> json) {
    return WalletWithdrawalModel(
      id: (json['id'] is int) ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      withdrawalNumber: json['withdrawal_number']?.toString() ?? '',
      amount: (json['amount'] is num)
          ? (json['amount'] as num).toDouble()
          : double.tryParse(json['amount']?.toString() ?? '0') ?? 0.0,
      fee: (json['fee'] is num)
          ? (json['fee'] as num).toDouble()
          : double.tryParse(json['fee']?.toString() ?? '0') ?? 2500.0,
      netAmount: (json['net_amount'] is num)
          ? (json['net_amount'] as num).toDouble()
          : double.tryParse(json['net_amount']?.toString() ?? '0') ?? 0.0,
      payoutChannel: json['payout_channel']?.toString() ?? '',
      accountNumber: json['account_number']?.toString() ?? '',
      accountName: json['account_name']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PENDING',
      createdAt: json['created_at']?.toString(),
      processedAt: json['processed_at']?.toString(),
      adminNotes: json['admin_notes']?.toString(),
    );
  }
}
