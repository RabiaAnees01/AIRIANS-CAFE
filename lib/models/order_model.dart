class OrderModel {
  const OrderModel({
    required this.id,
    required this.number,
    required this.itemCount,
    required this.pickupTime,
    required this.token,
    required this.itemName,
    required this.total,
    this.status = 'Received',
  });

  final String id;
  final String number;
  final int itemCount;
  final String pickupTime;
  final String token;
  final String itemName;
  final int total;
  final String status;

  factory OrderModel.fromMap(String id, Map<String, dynamic> data) =>
      OrderModel(
        id: id,
        number: id.substring(0, id.length < 6 ? id.length : 6).toUpperCase(),
        itemCount: (data['itemCount'] as num?)?.toInt() ?? 1,
        pickupTime: data['pickupTime'] as String? ?? 'Not set',
        token: data['token'] as String? ?? 'Pending',
        itemName: data['itemName'] as String? ?? 'Order',
        total: (data['total'] as num?)?.toInt() ?? 0,
        status: data['status'] as String? ?? 'Received',
      );
}
