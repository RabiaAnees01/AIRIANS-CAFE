import 'package:material_ui/material_ui.dart';

import '../models/food_item.dart';
import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';
import '../widgets/food_item_image.dart';
import 'payment_screen.dart';

class CustomizeOrderScreen extends StatefulWidget {
  const CustomizeOrderScreen({required this.item, super.key});

  final FoodItem item;

  @override
  State<CustomizeOrderScreen> createState() => _CustomizeOrderScreenState();
}

class _CustomizeOrderScreenState extends State<CustomizeOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _rollNumber = TextEditingController();
  int _quantity = 1;
  String _spiceLevel = 'Medium';
  String _breakSlot = '11:30 AM Break';
  bool _extraCheese = false;
  bool _drink = false;
  bool _isLoadingProfile = true;
  bool _isStudentRole = false;
  late Stream<FoodItem?> _itemStream;

  List<String> get _selectedAddOns => [
    if (_extraCheese) 'Extra Cheese',
    if (_drink) 'Drink',
  ];

  int _maxQuantity(FoodItem item) {
    final stockQuantity = item.stockQuantity;
    return stockQuantity == null || stockQuantity > 99 ? 99 : stockQuantity;
  }

  int _totalFor(FoodItem item) => CafeteriaService.calculateOrderTotal(
    unitPrice: item.price,
    itemCount: _quantity,
    addOns: _selectedAddOns,
  );

  @override
  void initState() {
    super.initState();
    _itemStream = CafeteriaService.instance.watchMenuItem(widget.item.id);
    _loadRollNumber();
  }

  @override
  void didUpdateWidget(covariant CustomizeOrderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id) {
      _itemStream = CafeteriaService.instance.watchMenuItem(widget.item.id);
    }
  }

  Future<void> _loadRollNumber() async {
    try {
      final profile = await CafeteriaService.instance.getCurrentUserProfile();
      if (mounted) {
        final role = profile['role'];
        _isStudentRole =
            role is String && CafeteriaService.normalizeRole(role) == 'student';
        final rollNumber = profile['rollNumber'] ?? profile['roleId'];
        _rollNumber.text = _isStudentRole && rollNumber is String
            ? rollNumber
            : '';
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Unable to load your profile: '
              '${CafeteriaService.friendlyError(error)}',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingProfile = false);
    }
  }

  @override
  void dispose() {
    _rollNumber.dispose();
    super.dispose();
  }

  Future<void> _confirmOrder(FoodItem item) async {
    if (!_formKey.currentState!.validate()) return;
    if (_quantity > _maxQuantity(item)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The available quantity changed. Update your order.'),
        ),
      );
      return;
    }
    final total = _totalFor(item);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Your Order!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PriceLine(
              label: '$_quantity × ${item.name}',
              price: item.price * _quantity,
            ),
            if (_extraCheese)
              _PriceLine(
                label: '$_quantity × Extra Cheese',
                price: 50 * _quantity,
              ),
            if (_drink)
              _PriceLine(label: '$_quantity × Drink', price: 50 * _quantity),
            const Divider(height: 24),
            _PriceLine(label: 'Total', price: total, bold: true),
            const SizedBox(height: 8),
            Text(
              'Pickup: $_breakSlot',
              style: const TextStyle(color: AppTheme.muted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm Order'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    Navigator.pushNamed(
      context,
      '/payment',
      arguments: PaymentCheckout(
        itemId: item.id,
        itemName: item.name,
        itemCount: _quantity,
        pickupTime: _breakSlot,
        rollNumber: _rollNumber.text,
        spiceLevel: _spiceLevel,
        addOns: _selectedAddOns,
        total: total,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<FoodItem?>(
      stream: _itemStream,
      builder: (context, itemSnapshot) {
        if (itemSnapshot.hasError) {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                tooltip: 'Back',
                onPressed: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  } else {
                    Navigator.pushReplacementNamed(context, '/home');
                  }
                },
                icon: const Icon(Icons.arrow_back),
              ),
              title: const Text('Customize Order'),
            ),
            body: Center(
              child: Text(
                'Unable to load current menu price: '
                '${CafeteriaService.friendlyError(itemSnapshot.error!)}',
              ),
            ),
          );
        }
        if (itemSnapshot.hasData && itemSnapshot.data == null) {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                tooltip: 'Back',
                onPressed: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  } else {
                    Navigator.pushReplacementNamed(context, '/home');
                  }
                },
                icon: const Icon(Icons.arrow_back),
              ),
              title: const Text('Customize Order'),
            ),
            body: Center(child: Text('This menu item is no longer available.')),
          );
        }
        final item = itemSnapshot.data ?? widget.item;
        return _buildOrderForm(context, item);
      },
    );
  }

  Widget _buildOrderForm(BuildContext context, FoodItem item) {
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
                  leading: SizedBox(
                    width: 58,
                    height: 58,
                    child: FoodItemImage(
                      item: item,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  title: Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    item.description.isEmpty
                        ? 'Rs. ${item.price}'
                        : 'Rs. ${item.price}\n${item.description}',
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('Quantity', style: Theme.of(context).textTheme.titleMedium),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Decrease quantity',
                    onPressed: _quantity > 1
                        ? () => setState(() => _quantity--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text(
                      '$_quantity',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Increase quantity',
                    onPressed: _quantity < _maxQuantity(item)
                        ? () => setState(() => _quantity++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Spice Level',
                style: Theme.of(context).textTheme.titleMedium,
              ),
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
                enabled: _isStudentRole,
                decoration: const InputDecoration(
                  labelText: 'Roll Number',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter your roll number'
                    : null,
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                alignment: Alignment.center,
                child: Text(
                  'Total: Rs. ${_totalFor(item)}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              ElevatedButton(
                onPressed:
                    _isLoadingProfile || !_isStudentRole || !item.isOrderable
                    ? null
                    : () => _confirmOrder(item),
                child: Text(
                  item.isOrderable
                      ? 'Confirm Order'
                      : item.ownerVendorId == null
                      ? 'Vendor Setup Needed'
                      : 'Out of Stock',
                ),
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
        Text(
          label,
          style: TextStyle(fontWeight: bold ? FontWeight.w700 : null),
        ),
        Text(
          'Rs. $price',
          style: TextStyle(fontWeight: bold ? FontWeight.w700 : null),
        ),
      ],
    ),
  );
}
