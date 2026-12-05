import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class TrackOrderScreen extends StatefulWidget {
  const TrackOrderScreen({super.key});

  @override
  State<TrackOrderScreen> createState() => _TrackOrderScreenState();
}

class _TrackOrderScreenState extends State<TrackOrderScreen> {
  int _currentStep = 1;
  static const _steps = ['Received', 'Preparing', 'Ready'];

  @override
  Widget build(BuildContext context) {
    final statusMessage = switch (_currentStep) {
      0 => 'Your Order Has Been Received!',
      2 => 'Your Order is Ready!',
      _ => 'Your Order is Being Prepared!',
    };
    final instruction = _currentStep == 2
        ? 'Please collect your order at the counter.'
        : 'Please wait for your QR token at the counter.';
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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(
              children: List.generate(_steps.length, (index) {
                final active = index <= _currentStep;
                return Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _currentStep = index),
                    borderRadius: BorderRadius.circular(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            if (index > 0)
                              Expanded(
                                child: Container(
                                  height: 3,
                                  color: index <= _currentStep
                                      ? AppTheme.emerald
                                      : AppTheme.border,
                                ),
                              ),
                            CircleAvatar(
                              radius: 16,
                              backgroundColor:
                                  active ? AppTheme.emerald : AppTheme.border,
                              child: Icon(
                                index < _currentStep
                                    ? Icons.check
                                    : Icons.circle,
                                size: index < _currentStep ? 18 : 10,
                                color: Colors.white,
                              ),
                            ),
                            if (index < _steps.length - 1)
                              Expanded(
                                child: Container(
                                  height: 3,
                                  color: index < _currentStep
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
                            fontWeight:
                                index == _currentStep ? FontWeight.w700 : null,
                          ),
                        ),
                      ],
                    ),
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
                    const CircleAvatar(
                      radius: 30,
                      backgroundColor: Color(0xFFE7F8F1),
                      child: Icon(
                        Icons.check,
                        color: AppTheme.emerald,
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
                    const Text(
                      'Token #AUMC2487',
                      style: TextStyle(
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
              onPressed: () =>
                  Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false),
              child: const Text('Back to Home'),
            ),
          ],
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
            filled = fx == 0 ||
                fx == 6 ||
                fy == 0 ||
                fy == 6 ||
                (fx >= 2 && fx <= 4 && fy >= 2 && fy <= 4);
          }
        }
        if (filled) {
          canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell, cell),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
