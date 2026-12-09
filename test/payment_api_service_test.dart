import 'package:flutter_test/flutter_test.dart';

import 'package:aumc_cafeteria/services/payment_api_service.dart';

void main() {
  group('PaymentApiService', () {
    test('validates Pakistani mobile numbers with optional separators', () {
      expect(
        PaymentApiService.isValidPakistaniMobileNumber('0300-1234567'),
        isTrue,
      );
      expect(
        PaymentApiService.isValidPakistaniMobileNumber('03001234567'),
        isTrue,
      );
      expect(
        PaymentApiService.isValidPakistaniMobileNumber('030-1234567'),
        isFalse,
      );
      expect(
        PaymentApiService.isValidPakistaniMobileNumber('021-1234567'),
        isFalse,
      );
      expect(
        PaymentApiService.isValidPakistaniMobileNumber('0300abc1234567'),
        isFalse,
      );
    });

    test('validates bank account and transfer reference input', () async {
      expect(
        PaymentApiService.isValidBankAccountOrReference('PK36MEZN123456'),
        isTrue,
      );
      expect(
        PaymentApiService.isValidBankAccountOrReference('12345678'),
        isTrue,
      );
      expect(PaymentApiService.isValidBankAccountOrReference(''), isFalse);
      expect(PaymentApiService.isValidBankAccountOrReference('abc'), isFalse);
      expect(PaymentApiService.isValidBankAccountOrReference('****'), isFalse);

      final result = await PaymentApiService().initiateBankPayment(
        orderId: 'order-456',
        amount: 350,
        bankName: 'Meezan Bank',
        accountOrIban: 'PK36MEZN123456',
        referenceNumber: 'order-456',
      );
      expect(result.success, isTrue);
      expect(result.transactionId, startsWith('SANDBOX-BANK-'));
    });

    test('simulates and verifies a validated JazzCash transaction', () async {
      final service = PaymentApiService();
      final result = await service.initiateJazzCashPayment(
        orderId: 'order-123',
        amount: 250,
        mobileNumber: '0300-1234567',
      );

      expect(result.success, isTrue);
      expect(result.paymentMethod, 'JazzCash');
      expect(result.transactionId, startsWith('SANDBOX-JAZZCASH-'));
      expect(result.status, 'Paid');

      final verification = await service.verifyPaymentStatus(
        transactionId: result.transactionId!,
      );
      expect(verification.success, isTrue);
      expect(verification.transactionId, result.transactionId);

      final missingTransaction = await service.verifyPaymentStatus(
        transactionId: 'unknown-transaction',
      );
      expect(missingTransaction.success, isFalse);
    });

    test(
      'rejects invalid payment data without starting a transaction',
      () async {
        final service = PaymentApiService();
        final mobileResult = await service.initiateJazzCashPayment(
          orderId: 'order-123',
          amount: 250,
          mobileNumber: '12345',
        );
        final bankResult = await service.initiateBankPayment(
          orderId: 'order-123',
          amount: 250,
          bankName: 'Unsupported Bank',
          accountOrIban: '',
          referenceNumber: '',
        );

        expect(mobileResult.success, isFalse);
        expect(bankResult.success, isFalse);
      },
    );
  });
}
