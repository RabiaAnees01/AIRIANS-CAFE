import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class PaymentResult {
  const PaymentResult({
    required this.success,
    required this.transactionId,
    required this.paymentMethod,
    required this.status,
    required this.message,
    required this.timestamp,
  });

  final bool success;
  final String? transactionId;
  final String paymentMethod;
  final String status;
  final String message;
  final DateTime timestamp;

  factory PaymentResult.fromJson(
    Map<String, dynamic> json, {
    required String paymentMethod,
  }) {
    final timestampValue = json['timestamp'];
    final responseTransactionId = json['transactionId'];
    final responsePaymentMethod = json['paymentMethod'];
    final responseStatus = json['status'];
    final responseMessage = json['message'];
    return PaymentResult(
      success: json['success'] == true,
      transactionId: responseTransactionId is String
          ? responseTransactionId
          : null,
      paymentMethod: responsePaymentMethod is String
          ? responsePaymentMethod
          : paymentMethod,
      status: responseStatus is String ? responseStatus : 'Failed',
      message: responseMessage is String
          ? responseMessage
          : 'The payment request failed.',
      timestamp: timestampValue is String
          ? DateTime.tryParse(timestampValue) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  factory PaymentResult.failure({
    required String paymentMethod,
    required String message,
  }) => PaymentResult(
    success: false,
    transactionId: null,
    paymentMethod: paymentMethod,
    status: 'Failed',
    message: message,
    timestamp: DateTime.now(),
  );
}

class PaymentApiService {
  PaymentApiService({http.Client? client}) : _client = client ?? http.Client();

  static final instance = PaymentApiService();

  static const baseUrl = String.fromEnvironment('PAYMENT_API_BASE_URL');
  static const merchantId = String.fromEnvironment('PAYMENT_MERCHANT_ID');

  // Use only a server-issued backend token here; gateway secrets belong server-side.
  static const apiKey = String.fromEnvironment('PAYMENT_API_KEY');
  static const isSandboxMode = bool.fromEnvironment(
    'PAYMENT_SANDBOX_MODE',
    defaultValue: true,
  );

  static const bankNames = [
    'Meezan Bank',
    'HBL',
    'UBL',
    'Allied Bank',
    'Bank Alfalah',
  ];

  static const _timeout = Duration(seconds: 8);
  final http.Client _client;

  void dispose() {
    _client.close();
  }

  static bool isValidPakistaniMobileNumber(String value) {
    final normalized = value.replaceAll(RegExp(r'[\s-]'), '');
    return RegExp(r'^03\d{9}$').hasMatch(normalized);
  }

  static bool isValidBankAccountOrReference(String value) =>
      RegExp(r'^[A-Za-z0-9][A-Za-z0-9 ./-]{3,33}$').hasMatch(value.trim());

  Future<PaymentResult> initiateJazzCashPayment({
    required String orderId,
    required double amount,
    required String mobileNumber,
  }) {
    final normalizedNumber = mobileNumber.replaceAll(RegExp(r'\D'), '');
    if (orderId.trim().isEmpty || !amount.isFinite || amount <= 0) {
      return Future.value(
        PaymentResult.failure(
          paymentMethod: 'JazzCash',
          message: 'A valid order and amount are required.',
        ),
      );
    }
    if (!isValidPakistaniMobileNumber(mobileNumber)) {
      return Future.value(
        PaymentResult.failure(
          paymentMethod: 'JazzCash',
          message: 'Enter a valid Pakistani mobile number (11 digits).',
        ),
      );
    }

    return _useSimulation
        ? _simulate(orderId: orderId, amount: amount, method: 'JazzCash')
        : _post('/payments/jazzcash', {
            'orderId': orderId,
            'amount': amount,
            'mobileNumber': normalizedNumber,
          }, paymentMethod: 'JazzCash');
  }

  Future<PaymentResult> initiateBankPayment({
    required String orderId,
    required double amount,
    required String bankName,
    required String accountOrIban,
    required String referenceNumber,
  }) {
    if (orderId.trim().isEmpty || !amount.isFinite || amount <= 0) {
      return Future.value(
        PaymentResult.failure(
          paymentMethod: 'Bank',
          message: 'A valid order and amount are required.',
        ),
      );
    }
    if (!bankNames.contains(bankName) ||
        !isValidBankAccountOrReference(accountOrIban) ||
        referenceNumber.trim().isEmpty) {
      return Future.value(
        PaymentResult.failure(
          paymentMethod: 'Bank',
          message: 'Enter a supported bank, account/IBAN, and reference.',
        ),
      );
    }

    return _useSimulation
        ? _simulate(orderId: orderId, amount: amount, method: 'Bank')
        : _post('/payments/bank-transfer', {
            'orderId': orderId,
            'amount': amount,
            'bankName': bankName,
            'accountOrIban': accountOrIban.trim(),
            'referenceNumber': referenceNumber.trim(),
          }, paymentMethod: 'Bank');
  }

  Future<PaymentResult> verifyPaymentStatus({required String transactionId}) {
    if (transactionId.trim().isEmpty) {
      return Future.value(
        PaymentResult.failure(
          paymentMethod: 'Unknown',
          message: 'A transaction ID is required to verify payment.',
        ),
      );
    }

    if (_useSimulation) {
      return _simulateVerification(transactionId.trim());
    }
    return _get(
      '/payments/status/${Uri.encodeComponent(transactionId.trim())}',
      paymentMethod: 'Unknown',
    );
  }

  bool get _useSimulation =>
      isSandboxMode ||
      baseUrl.trim().isEmpty ||
      merchantId.trim().isEmpty ||
      apiKey.trim().isEmpty;

  bool get isSimulationMode => _useSimulation;

  Future<PaymentResult> _simulate({
    required String orderId,
    required double amount,
    required String method,
  }) {
    final transactionId =
        'SANDBOX-${method.toUpperCase()}-${orderId.toUpperCase()}';
    return Future.value(
      PaymentResult(
        success: true,
        transactionId: transactionId,
        paymentMethod: method,
        status: 'Paid',
        message:
            'Sandbox payment of Rs. ${amount.toStringAsFixed(2)} approved.',
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<PaymentResult> _simulateVerification(String transactionId) {
    if (!transactionId.startsWith('SANDBOX-JAZZCASH-') &&
        !transactionId.startsWith('SANDBOX-BANK-')) {
      return Future.value(
        PaymentResult.failure(
          paymentMethod: 'Unknown',
          message: 'The sandbox could not find this transaction.',
        ),
      );
    }
    return Future.value(
      PaymentResult(
        success: true,
        transactionId: transactionId,
        paymentMethod: 'Unknown',
        status: 'Paid',
        message: 'Sandbox transaction verified.',
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<PaymentResult> _post(
    String path,
    Map<String, dynamic> payload, {
    required String paymentMethod,
  }) => _request(
    () => _client
        .post(_uri(path), headers: _headers, body: jsonEncode(payload))
        .timeout(_timeout),
    paymentMethod: paymentMethod,
  );

  Future<PaymentResult> _get(String path, {required String paymentMethod}) =>
      _request(
        () => _client.get(_uri(path), headers: _headers).timeout(_timeout),
        paymentMethod: paymentMethod,
      );

  Uri _uri(String path) {
    final cleanedBase = baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$cleanedBase$normalizedPath');
  }

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'x-merchant-id': merchantId,
    'authorization': 'Bearer $apiKey',
  };

  Future<PaymentResult> _request(
    Future<http.Response> Function() send, {
    required String paymentMethod,
  }) async {
    try {
      final response = await send();
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return PaymentResult.failure(
          paymentMethod: paymentMethod,
          message: 'The payment service returned an invalid response.',
        );
      }
      final result = PaymentResult.fromJson(
        decoded,
        paymentMethod: paymentMethod,
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return PaymentResult.failure(
          paymentMethod: paymentMethod,
          message: result.message,
        );
      }
      return result;
    } on TimeoutException {
      return PaymentResult.failure(
        paymentMethod: paymentMethod,
        message: 'The payment service timed out. Please try again.',
      );
    } on http.ClientException {
      return PaymentResult.failure(
        paymentMethod: paymentMethod,
        message: 'Unable to connect to the payment service.',
      );
    } on FormatException {
      return PaymentResult.failure(
        paymentMethod: paymentMethod,
        message: 'The payment service returned an invalid response.',
      );
    }
  }
}
