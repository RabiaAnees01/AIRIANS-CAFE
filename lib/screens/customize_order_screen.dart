import 'package:material_ui/material_ui.dart';

import '../models/food_item.dart';
import '../theme/app_theme.dart';

class CustomizeOrderScreen extends StatefulWidget {
  const CustomizeOrderScreen({required this.item, super.key});

  final FoodItem item;

  @override
  State<CustomizeOrderScreen> createState() => _CustomizeOrderScreenState();
}

class _CustomizeOrderScreenState extends State<CustomizeOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _rollNumber = TextEditingController(text: '243746');
  String _spiceLevel = 'Medium';
  String _breakSlot = '11:30 AM Break';
  bool _extraCheese = false;
  bool _drink = false;

  int get _total =>
      widget.item.price + (_extraCheese ? 50 : 0) + (_drink ? 50 : 0);

  @override
  void dispose() {
    _rollNumber.dispose();
    super.dispose();
  }

  Future<void> _confirmOrder() async {
    if (!_formKey.currentState!.validate()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Your Order!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PriceLine(label: widget.item.name, price: widget.item.price),
            if (_extraCheese)
              const _PriceLine(label: 'Extra Cheese', price: 50),
            if (_drink) const _PriceLine(label: 'Drink', price: 50),
            const Divider(height: 24),
            _PriceLine(label: 'Total', price: _total, bold: true),
            const SizedBox(height: 8),
            Text('Pickup: $_breakSlot', style: const TextStyle(color: AppTheme.muted)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pre-order confirmed!')),
    );
    Navigator.pushReplacementNamed(context, '/track-order');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Customize Order'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.background,
                    child: Icon(widget.item.icon, color: AppTheme.navy),
                  ),
                  title: Text(
                    widget.item.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('Rs. ${widget.item.price}'),
                ),
              ),
              const SizedBox(height: 20),
              Text('Spice Level', style: Theme.of(context).textTheme.titleMedium),
              RadioGroup<String>(
                groupValue: _spiceLevel,
                onChanged: (value) {
                  if (value != null) setState(() => _spiceLevel = value);
                },
                child: Column(
                  children: ['Mild', 'Medium', 'Hot']
                      .map(
                        (level) => RadioListTile<String>(
                          contentPadding: EdgeInsets.zero,
                          title: Text(level),
                          value: level,
                          activeColor: AppTheme.navy,
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 8),
              Text('Add-Ons', style: Theme.of(context).textTheme.titleMedium),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Extra Cheese (+Rs. 50)'),
                value: _extraCheese,
                activeColor: AppTheme.navy,
                onChanged: (value) =>
                    setState(() => _extraCheese = value ?? false),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Drink (+Rs. 50)'),
                value: _drink,
                activeColor: AppTheme.navy,
                onChanged: (value) => setState(() => _drink = value ?? false),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _breakSlot,
                decoration: const InputDecoration(
                  labelText: 'Pickup Break Slot',
                  prefixIcon: Icon(Icons.schedule),
                ),
                items: const [
                  DropdownMenuItem(
                    value: '11:30 AM Break',
                    child: Text('11:30 AM Break'),
                  ),
                  DropdownMenuItem(
                    value: '12:30 PM Break',
                    child: Text('12:30 PM Break'),
                  ),
                  DropdownMenuItem(
                    value: '01:30 PM Break',
                    child: Text('01:30 PM Break'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _breakSlot = value);
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _rollNumber,
                decoration: const InputDecoration(
                  labelText: 'Roll Number',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Enter your roll number'
                        : null,
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                alignment: Alignment.center,
                child: Text(
                  'Total: Rs. $_total',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              ElevatedButton(
                onPressed: _confirmOrder,
                child: const Text('Confirm Pre-Order'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriceLine extends StatelessWidget {
  const _PriceLine({
    required this.label,
    required this.price,
    this.bold = false,
  });

  final String label;
  final int price;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontWeight: bold ? FontWeight.w700 : null)),
        Text(
          'Rs. $price',
          style: TextStyle(fontWeight: bold ? FontWeight.w700 : null),
        ),
      ],
    ),
  );
}
