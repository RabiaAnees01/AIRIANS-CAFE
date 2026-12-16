import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../theme/app_theme.dart';

class PaymentQrDetails {
  const PaymentQrDetails({
    required this.orderId,
    required this.paymentMethod,
    required this.amount,
    required this.message,
  });

  final String orderId;
  final String paymentMethod;
  final int amount;
  final String message;
}

class PaymentQrScreen extends StatelessWidget {
  const PaymentQrScreen({required this.details, super.key});

  final PaymentQrDetails details;

  String get _methodLabel => switch (details.paymentMethod) {
    'JazzCash' => 'JazzCash',
    'Bank' => 'Bank Payment / Transfer',
    _ => 'Cash on Delivery (COD)',
  };

  @override
  Widget build(BuildContext context) {
    final cleanOrderId = details.orderId.trim();
    final safeAmount = details.amount < 0 ? 0 : details.amount;
    final cleanMessage = details.message.trim();
    final qrData =
        'AIRIANS CAFE\nOrder: $cleanOrderId\n'
        'Amount: Rs. $safeAmount\nPayment: $_methodLabel';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order QR Code'),
        leading: IconButton(
          tooltip: 'Back to menu',
          onPressed: () => Navigator.pushNamedAndRemoveUntil(
            context,
            '/home',
            (route) => false,
          ),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Order confirmed',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(cleanMessage, textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AppTheme.border),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: QrImageView(
                        data: qrData,
                        version: QrVersions.auto,
                        size: 240,
                        backgroundColor: Colors.white,
                        semanticsLabel: 'QR code for order $cleanOrderId',
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Order $cleanOrderId',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$_methodLabel • Rs. $safeAmount',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.muted),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pushReplacementNamed(
                        context,
                        '/track-order',
                        arguments: cleanOrderId,
                      ),
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: const Text('Continue to order tracking'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
