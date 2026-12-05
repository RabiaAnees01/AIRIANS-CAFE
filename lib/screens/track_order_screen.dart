import 'package:material_ui/material_ui.dart';

import '../models/order_model.dart';
import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';

class TrackOrderScreen extends StatelessWidget {
  const TrackOrderScreen({super.key});

  static const _steps = ['Received', 'Preparing', 'Ready'];

  @override
  Widget build(BuildContext context) {
    final orderId = ModalRoute.of(context)?.settings.arguments;
    final stream = orderId is String
        ? CafeteriaService.instance.watchOrder(orderId)
        : CafeteriaService.instance.watchLatestOrderForCurrentUser();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Track Order'),
      ),
      body: SafeArea(
        child: StreamBuilder<OrderModel?>(
          stream: stream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Unable to track order: ${snapshot.error}'),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final order = snapshot.data;
            if (order == null) {
              return const Center(child: Text('You have no active orders.'));
            }

            final currentStep = _steps
                .indexOf(order.status)
                .clamp(0, _steps.length - 1);
            final statusMessage = switch (order.status) {
              'Received' => 'Your Order Has Been Received!',
              'Ready' => 'Your Order is Ready!',
              _ => 'Your Order is Being Prepared!',
            };
            final instruction = order.status == 'Ready'
                ? 'Please collect your order at the counter.'
                : 'Please wait for your order to be prepared.';
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Row(
                  children: List.generate(_steps.length, (index) {
                    final active = index <= currentStep;
                    return Expanded(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              if (index > 0)
                                Expanded(
                                  child: Container(
                                    height: 3,
                                    color: index <= currentStep
                                        ? AppTheme.emerald
                                        : AppTheme.border,
                                  ),
                                ),
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: active
                                    ? AppTheme.emerald
                                    : AppTheme.border,
                                child: Icon(
                                  index < currentStep
                                      ? Icons.check
                                      : Icons.circle,
                                  size: index < currentStep ? 18 : 10,
                                  color: Colors.white,
                                ),
                              ),
                              if (index < _steps.length - 1)
                                Expanded(
                                  child: Container(
                                    height: 3,
                                    color: index < currentStep
                                        ? AppTheme.emerald
                                        : AppTheme.border,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _steps[index],
                            style: TextStyle(
                              fontSize: 12,
                              color: active ? AppTheme.navy : AppTheme.muted,
                              fontWeight: index == currentStep
                                  ? FontWeight.w700
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 30),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: order.status == 'Ready'
                              ? const Color(0xFFE7F8F1)
                              : AppTheme.background,
                          child: Icon(
                            order.status == 'Ready'
                                ? Icons.check
                                : Icons.receipt_long_outlined,
                            color: order.status == 'Ready'
                                ? AppTheme.emerald
                                : AppTheme.navy,
                            size: 34,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          statusMessage,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${order.itemName} • Rs. ${order.total}',
                          style: const TextStyle(color: AppTheme.muted),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          instruction,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppTheme.muted),
                        ),
                        const SizedBox(height: 22),
                        Container(
                          width: 194,
                          height: 194,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: AppTheme.border),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const CustomPaint(painter: _TokenQrPainter()),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Token #${order.token}',
                          style: const TextStyle(
                            color: AppTheme.navy,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.navy,
                  ),
                  onPressed: () => Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/home',
                    (_) => false,
                  ),
                  child: const Text('Back to Home'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TokenQrPainter extends CustomPainter {
  const _TokenQrPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 21;
    final paint = Paint()..color = AppTheme.navy;
    bool inFinder(int x, int y, int left, int top) =>
        x >= left && x < left + 7 && y >= top && y < top + 7;

    for (var y = 0; y < 21; y++) {
      for (var x = 0; x < 21; x++) {
        var filled = ((x * 7 + y * 11 + x * y) % 5) < 2;
        for (final origin in const [(0, 0), (14, 0), (0, 14)]) {
          if (inFinder(x, y, origin.$1, origin.$2)) {
            final fx = x - origin.$1;
            final fy = y - origin.$2;
            filled =
                fx == 0 ||
                fx == 6 ||
                fy == 0 ||
                fy == 6 ||
                (fx >= 2 && fx <= 4 && fy >= 2 && fy <= 4);
          }
        }
        if (filled) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
