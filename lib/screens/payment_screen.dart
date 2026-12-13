import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/cafeteria_service.dart';
import '../services/payment_api_service.dart';
import '../theme/app_theme.dart';
import 'payment_qr_screen.dart';

class PaymentCheckout {
  const PaymentCheckout({
    required this.itemId,
    required this.itemName,
    required this.itemCount,
    required this.pickupTime,
    required this.rollNumber,
    required this.spiceLevel,
    required this.addOns,
    required this.total,
  });

  final String itemId;
  final String itemName;
  final int itemCount;
  final String pickupTime;
  final String rollNumber;
  final String spiceLevel;
  final List<String> addOns;
  final int total;
}

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({required this.checkout, super.key});

  final PaymentCheckout checkout;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  static const _processingTimeout = Duration(seconds: 8);

  final _formKey = GlobalKey<FormState>();
  final _mobileNumber = TextEditingController();
  final _accountOrIban = TextEditingController();
  final _service = CafeteriaService.instance;
  final _paymentApi = PaymentApiService.instance;
  late final String _orderId;
  String _paymentMethod = 'JazzCash';
  String _bankName = PaymentApiService.bankNames.first;
  bool _isPaying = false;
  bool _hasCreatedOrder = false;
  bool _paymentApproved = false;
  String? _transactionId;
  String? _message;

  @override
  void initState() {
    super.initState();
    _orderId = _service.newOrderId();
  }

  @override
  void dispose() {
    _mobileNumber.dispose();
    _accountOrIban.dispose();
    super.dispose();
  }

  Future<String?> _processPayment() async {
    if (_hasCreatedOrder) {
      if (!_paymentApproved) {
        await _service
            .updateOrderPayment(
              orderId: _orderId,
              paymentMethod: _paymentMethod,
              paymentStatus: 'Pending',
            )
            .timeout(_processingTimeout);
      }
    } else {
      await _service
          .createOrder(
            orderId: _orderId,
            itemId: widget.checkout.itemId,
            itemName: widget.checkout.itemName,
            itemCount: widget.checkout.itemCount,
            pickupTime: widget.checkout.pickupTime,
            rollNumber: widget.checkout.rollNumber,
            spiceLevel: widget.checkout.spiceLevel,
            addOns: widget.checkout.addOns,
            paymentMethod: _paymentMethod,
            expectedTotal: widget.checkout.total,
          )
          .timeout(_processingTimeout);
      _hasCreatedOrder = true;
    }

    if (_paymentMethod == 'Cash') return null;

    if (!_paymentApproved) {
      final result = _paymentMethod == 'JazzCash'
          ? await _paymentApi
                .initiateJazzCashPayment(
                  orderId: _orderId,
                  amount: widget.checkout.total.toDouble(),
                  mobileNumber: _mobileNumber.text.trim(),
                )
                .timeout(_processingTimeout)
          : await _paymentApi
                .initiateBankPayment(
                  orderId: _orderId,
                  amount: widget.checkout.total.toDouble(),
                  bankName: _bankName,
                  accountOrIban: _accountOrIban.text.trim(),
                  referenceNumber: _orderId,
                )
                .timeout(_processingTimeout);

      if (!result.success || result.transactionId == null) {
        return result.message;
      }
      var transactionId = result.transactionId!;
      if (result.status.toLowerCase() != 'paid') {
        final verification = await _paymentApi
            .verifyPaymentStatus(transactionId: transactionId)
            .timeout(_processingTimeout);
        if (!verification.success ||
            verification.transactionId != transactionId ||
            verification.status.toLowerCase() != 'paid') {
          return verification.message;
        }
        transactionId = verification.transactionId!;
      }
      _paymentApproved = true;
      _transactionId = transactionId;
    }

    await _service
        .updateOrderPayment(
          orderId: _orderId,
          paymentMethod: _paymentMethod,
          paymentStatus: 'Paid',
          transactionId: _transactionId,
        )
        .timeout(_processingTimeout);
    return null;
  }

  Future<void> _submitPayment() async {
    if (_isPaying || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isPaying = true;
      _message = null;
    });

    String? confirmationMessage;
    try {
      final failureMessage = await _processPayment().timeout(
        _processingTimeout,
      );
      if (!mounted) return;
      if (failureMessage != null) {
        _showError(failureMessage);
        return;
      }
      confirmationMessage = _paymentMethod == 'Cash'
          ? 'Order confirmed. Pay when you collect it.'
          : 'Payment confirmed. Your order is being tracked.';
    } on TimeoutException catch (error) {
      if (_paymentApproved) {
        confirmationMessage =
            'Payment was confirmed, but the order status update timed out. '
            'Your order ID is $_orderId; its status may take a moment to refresh. '
            'Contact the cafeteria if the payment is not reflected.';
      } else {
        _showError(CafeteriaService.friendlyError(error));
      }
    } catch (error) {
      if (_paymentApproved) {
        confirmationMessage =
            'Payment was confirmed, but the order status could not be updated: '
            '${CafeteriaService.friendlyError(error)} '
            'Your order ID is $_orderId; contact the cafeteria if it is not reflected.';
      } else {
        _showError(CafeteriaService.friendlyError(error));
      }
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }

    if (mounted && confirmationMessage != null) {
      _navigateToOrder(confirmationMessage);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _message = message);
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _navigateToOrder(String message) {
    if (!mounted) return;
    Navigator.pushReplacementNamed(
      context,
      '/payment-qr',
      arguments: PaymentQrDetails(
        orderId: _orderId,
        paymentMethod: _paymentMethod,
        amount: widget.checkout.total,
        message: message,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final checkout = widget.checkout;
    return Scaffold(
      appBar: AppBar(
        title: const Text('AIRIANS CAFE • Payment'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _isPaying ? null : () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
          child: Form(
            key: _formKey,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Complete your order',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 14),
                    _OrderSummaryCard(
                      orderId: _orderId,
                      itemName: checkout.itemName,
                      itemCount: checkout.itemCount,
                      pickupTime: checkout.pickupTime,
                      rollNumber: checkout.rollNumber,
                      spiceLevel: checkout.spiceLevel,
                      addOns: checkout.addOns,
                      total: checkout.total,
                    ),
                    const SizedBox(height: 20),
                    if (_paymentApi.isSimulationMode) ...[
                      const _PaymentMessage(
                        message: 'Demo payment mode is active. No real money will be charged.',
                      ),
                      const SizedBox(height: 14),
                    ],
                    Text(
                      'Choose payment method',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    _PaymentMethodCard(
                      title: 'Cash on Delivery (COD)',
                      subtitle: 'Pay in cash when your order arrives',
                      icon: Icons.payments_outlined,
                      selected: _paymentMethod == 'Cash',
                      onTap: _isPaying || _paymentApproved
                          ? null
                          : () => setState(() {
                              _paymentMethod = 'Cash';
                              _message = null;
                            }),
                    ),
                    const SizedBox(height: 8),
                    _PaymentMethodCard(
                      title: 'JazzCash',
                      subtitle: 'Pay securely using your mobile wallet',
                      icon: Icons.phone_android_outlined,
                      selected: _paymentMethod == 'JazzCash',
                      onTap: _isPaying || _paymentApproved
                          ? null
                          : () => setState(() {
                              _paymentMethod = 'JazzCash';
                              _message = null;
                            }),
                    ),
                    const SizedBox(height: 8),
                    _PaymentMethodCard(
<<<<<<< HEAD
                      title: 'Bank Payment / Transfer',
                      subtitle: 'Pay using your bank account or IBAN',
=======
                      title: 'Bank Transfer',
                      subtitle: 'Meezan, HBL, UBL, Allied Bank, Alfalah',
>>>>>>> origin/main
                      icon: Icons.account_balance_outlined,
                      selected: _paymentMethod == 'Bank',
                      onTap: _isPaying || _paymentApproved
                          ? null
                          : () => setState(() {
                              _paymentMethod = 'Bank';
                              _message = null;
                            }),
                    ),
                    if (_paymentMethod == 'JazzCash') ...[
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _mobileNumber,
                        enabled: !_isPaying && !_paymentApproved,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'JazzCash mobile number',
                          hintText: '03XX-XXXXXXX',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: (value) {
                          if (_paymentMethod != 'JazzCash') return null;
                          if (value == null ||
                              !PaymentApiService.isValidPakistaniMobileNumber(
                                value,
                              )) {
                            return 'Enter a valid Pakistani mobile number (11 digits)';
                          }
                          return null;
                        },
                      ),
                    ],
                    if (_paymentMethod == 'Bank') ...[
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _bankName,
                        decoration: const InputDecoration(
                          labelText: 'Select your bank',
                          prefixIcon: Icon(Icons.account_balance_outlined),
                        ),
                        items: PaymentApiService.bankNames
                            .map(
                              (bank) => DropdownMenuItem(
                                value: bank,
                                child: Text(bank),
                              ),
                            )
                            .toList(),
                        onChanged: _isPaying || _paymentApproved
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _bankName = value);
                                }
                              },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _accountOrIban,
                        enabled: !_isPaying && !_paymentApproved,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Account / IBAN or transfer reference',
                          hintText: 'Enter your account or payment reference',
                          prefixIcon: Icon(Icons.credit_card_outlined),
                        ),
                        validator: (value) {
                          if (_paymentMethod == 'Bank' &&
                              (value == null ||
                                  !PaymentApiService
                                      .isValidBankAccountOrReference(value))) {
                            return 'Enter a valid account, IBAN, or reference';
                          }
                          return null;
                        },
                      ),
                    ],
                    if (_message != null) ...[
                      const SizedBox(height: 14),
                      _PaymentMessage(message: _message!),
                    ],
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(18, 10, 18, 14),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isPaying ? null : _submitPayment,
                child: _isPaying
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _paymentMethod == 'Cash'
                            ? 'Confirm Order • Rs. ${checkout.total}'
                            : 'Pay Now • Rs. ${checkout.total}',
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  const _OrderSummaryCard({
    required this.orderId,
    required this.itemName,
    required this.itemCount,
    required this.pickupTime,
    required this.rollNumber,
    required this.spiceLevel,
    required this.addOns,
    required this.total,
  });

  final String orderId;
  final String itemName;
  final int itemCount;
  final String pickupTime;
  final String rollNumber;
  final String spiceLevel;
  final List<String> addOns;
  final int total;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Order Summary', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          _SummaryLine(label: 'Order ID', value: orderId),
          const SizedBox(height: 8),
          _SummaryLine(label: 'Items', value: '$itemCount × $itemName'),
          const SizedBox(height: 8),
          _SummaryLine(label: 'Pickup', value: pickupTime),
          const SizedBox(height: 8),
          _SummaryLine(label: 'Roll Number', value: rollNumber),
          const SizedBox(height: 8),
          _SummaryLine(label: 'Spice', value: spiceLevel),
          if (addOns.isNotEmpty) ...[
            const SizedBox(height: 8),
            _SummaryLine(label: 'Add-ons', value: addOns.join(', ')),
          ],
          const Divider(height: 24),
          _SummaryLine(
            label: 'Total Amount',
            value: 'Rs. $total',
            emphasize: true,
          ),
        ],
      ),
    ),
  );
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 105,
        child: Text(label, style: const TextStyle(color: AppTheme.muted)),
      ),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: TextStyle(
            color: emphasize ? AppTheme.navy : AppTheme.ink,
            fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
            fontSize: emphasize ? 17 : 14,
          ),
        ),
      ),
    ],
  );
}

class _PaymentMethodCard extends StatelessWidget {
  const _PaymentMethodCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    color: selected ? AppTheme.navy.withValues(alpha: 0.04) : Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: selected ? AppTheme.navy : AppTheme.border,
        width: selected ? 1.5 : 1,
      ),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.navy),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? AppTheme.navy : AppTheme.muted,
            ),
          ],
        ),
      ),
    ),
  );
}

class _PaymentMessage extends StatelessWidget {
  const _PaymentMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF4E5),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(message, style: const TextStyle(color: AppTheme.ink)),
  );
}
