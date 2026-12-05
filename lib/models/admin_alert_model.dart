class AdminAlertModel {
  const AdminAlertModel({
    required this.title,
    required this.time,
    required this.message,
  });

  final String title;
  final String time;
  final String message;

  static const List<AdminAlertModel> samples = [
    AdminAlertModel(
      title: 'Price Violation Detected',
      time: '2m ago',
      message: 'Pizza price is Rs. 550 (Official: Rs. 450)',
    ),
    AdminAlertModel(
      title: 'Unapproved Item',
      time: '5m ago',
      message: '"Extra Cheese Pizza" not in approved menu.',
    ),
    AdminAlertModel(
      title: 'High Stock Alert',
      time: '10m ago',
      message: 'Cold Drink stock is low (Only 2 left)',
    ),
  ];
}
