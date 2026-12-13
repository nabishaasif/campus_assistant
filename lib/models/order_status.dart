/// Where an order is on its way to the student.
enum OrderStatus {
  placed('Placed'),
  preparing('Preparing'),
  ready('Ready for pickup'),
  collected('Collected');

  const OrderStatus(this.label);

  final String label;

  /// The step after this one, or null once collected.
  OrderStatus? get next => index + 1 < values.length ? values[index + 1] : null;

  bool get isActive => this != collected;

  /// Orders saved before statuses existed have no status; treat them as
  /// just placed.
  static OrderStatus fromName(Object? name) {
    for (final s in values) {
      if (s.name == name) return s;
    }
    return placed;
  }
}
