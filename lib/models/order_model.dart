class OrderModel {
  const OrderModel({
    required this.number,
    required this.itemCount,
    required this.pickupTime,
    this.status = 'Pending',
  });

  final String number;
  final int itemCount;
  final String pickupTime;
  final String status;

  OrderModel copyWith({String? status}) => OrderModel(
    number: number,
    itemCount: itemCount,
    pickupTime: pickupTime,
    status: status ?? this.status,
  );
}
