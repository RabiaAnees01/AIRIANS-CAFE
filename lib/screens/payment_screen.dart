import 'package:material_ui/material_ui.dart';

import '../services/cafeteria_service.dart';
import '../services/payment_api_service.dart';
import '../theme/app_theme.dart';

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
  final _formKey = GlobalKey<FormState>();
  final _mobileNumber = TextEditingController();
  final _accountOrIban = TextEditingController();
  final _service = CafeteriaService.instance;
  final _paymentApi = PaymentApiService.instance;
  late final String _orderId;
  String _paymentMethod = 'JazzCash';
  String _bankName = PaymentApiService.bankNames.first;
  bool _isProcessing = false;
  bool _hasCreatedOrder = false;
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

  Future<void> _submitPayment() async {
    if (_isProcessing || !_formKey.currentState!.validate()) return;
    setState(() {
      _isProcessing = true;
      _message = null;
    });

    try {
      if (_hasCreatedOrder) {
        await _service.updateOrderPayment(
          orderId: _orderId,
          paymentMethod: _paymentMethod,
          paymentStatus: 'Pending',
        );
      } else {
        await _service.createOrder(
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
        );
        _hasCreatedOrder = true;
      }

      if (_paymentMethod != 'Cash') {
        final result = _paymentMethod == 'JazzCash'
            ? await _paymentApi.initiateJazzCashPayment(
                orderId: _orderId,
                amount: widget.checkout.total.toDouble(),
                mobileNumber: _mobileNumber.text.trim(),
              )
            : await _paymentApi.initiateBankPayment(
                orderId: _orderId,
                amount: widget.checkout.total.toDouble(),
                bankName: _bankName,
                accountOrIban: _accountOrIban.text.trim(),
                referenceNumber: _orderId,
              );
        if (!result.success || result.transactionId == null) {
          if (mounted) setState(() => _message = result.message);
          return;
        }
        if (result.status.toLowerCase() != 'paid') {
          final verification = await _paymentApi.verifyPaymentStatus(
            transactionId: result.transactionId!,
          );
          if (!verification.success ||
              verification.transactionId != result.transactionId ||
              verification.status.toLowerCase() != 'paid') {
            if (mounted) setState(() => _message = verification.message);
            return;
          }
        }
        await _service.updateOrderPayment(
          orderId: _orderId,
          paymentMethod: _paymentMethod,
          paymentStatus: 'Paid',
          transactionId: result.transactionId,
        );
      }

      if (!mounted) return;
      Navigator.pushReplacementNamed(
        context,
        '/track-order',
        arguments: _orderId,
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _message =
              'Unable to confirm your order: '
              '${CafeteriaService.friendlyError(error)}';
        });
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final checkout = widget.checkout;
    return Scaffold(
      appBar: AppBar(
        title: const Text('AIRIANS CAFE • Payment'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _isProcessing ? null : () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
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
                      title: 'Cash on Pickup',
                      subtitle: 'Pay when you collect your order',
                      icon: Icons.payments_outlined,
                      selected: _paymentMethod == 'Cash',
                      onTap: _isProcessing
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
                      onTap: _isProcessing
                          ? null
                          : () => setState(() {
                              _paymentMethod = 'JazzCash';
                              _message = null;
                            }),
                    ),
                    const SizedBox(height: 8),
                    _PaymentMethodCard(
                      title: 'Bank Transfer / Online Banking',
                      subtitle: 'Meezan, HBL, UBL, Allied Bank, Alfalah',
                      icon: Icons.account_balance_outlined,
                      selected: _paymentMethod == 'Bank',
                      onTap: _isProcessing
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
                        enabled: !_isProcessing,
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
                        onChanged: _isProcessing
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
                        enabled: !_isProcessing,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Account / IBAN or transfer reference',
                          hintText: 'Enter your account or payment reference',
                          prefixIcon: Icon(Icons.credit_card_outlined),
                        ),
                        validator: (value) {
                          if (_paymentMethod == 'Bank' &&
                              (value == null || value.trim().isEmpty)) {
                            return 'Enter an account, IBAN, or transfer reference';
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
                onPressed: _isProcessing ? null : _submitPayment,
                child: _isProcessing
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
    required this.total,
  });

  final String orderId;
  final String itemName;
  final int itemCount;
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
