import 'package:dio/dio.dart';
import '../models/wallet_model.dart';

class WalletRemoteDatasource {
  final Dio _dio;

  WalletRemoteDatasource(this._dio);

  // GET /api/v1/wallet/balance - Saldo aktif dan saldo pending (escrow)
  Future<WalletBalanceModel> getWalletBalance() async {
    try {
      final response = await _dio.get('/v1/wallet/balance');
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>;
        return WalletBalanceModel.fromJson(data);
      }
      throw Exception('Gagal memuat saldo dompet');
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal memuat saldo dompet');
    }
  }

  // POST /api/v1/wallet/withdrawals/request - Ajukan pencairan dana ke e-wallet / rekening
  Future<WalletWithdrawalModel> requestPayout({
    required double amount,
    required String payoutChannel,
    required String accountNumber,
    required String accountName,
  }) async {
    try {
      final response = await _dio.post(
        '/v1/wallet/withdrawals/request',
        data: {
          'amount': amount,
          'payout_channel': payoutChannel,
          'account_number': accountNumber,
          'account_name': accountName,
        },
      );

      if (response.statusCode == 201 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>;
        return WalletWithdrawalModel.fromJson(data);
      }
      throw Exception('Gagal mengajukan pencairan dana');
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal mengajukan pencairan dana');
    }
  }

  // GET /api/v1/wallet/withdrawals - Riwayat pencairan dana
  Future<List<WalletWithdrawalModel>> getMyWithdrawals() async {
    try {
      final response = await _dio.get('/v1/wallet/withdrawals');
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'];
        final list = (data is Map && data['data'] is List)
            ? data['data'] as List
            : (data is List ? data : []);
        return list.map((item) => WalletWithdrawalModel.fromJson(item as Map<String, dynamic>)).toList();
      }
      return [];
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal memuat riwayat penarikan');
    }
  }
}
