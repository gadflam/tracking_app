import 'package:cloud_firestore/cloud_firestore.dart';

enum Role {
  operation,
  accountant,
  admin,
  user;

  static Role parse(String? s) =>
      Role.values.firstWhere((r) => r.name == s, orElse: () => Role.user);

  String get label => switch (this) {
        Role.operation => 'Operation',
        Role.accountant => 'Accountant',
        Role.admin => 'Admin',
        Role.user => 'Customer',
      };
}

enum ShipmentStatus {
  picked('picked', 'Picked Up', 'Collected from the sender'),
  onTheWay('on_the_way', 'On the Way', 'In Transit'),
  arrived('arrived', 'Arrived', 'Reached the destination');

  const ShipmentStatus(this.key, this.label, this.hint);
  final String key;
  final String label;
  final String hint;

  static ShipmentStatus parse(String? k) =>
      ShipmentStatus.values.firstWhere((s) => s.key == k, orElse: () => ShipmentStatus.picked);
}

DateTime _date(dynamic v) => v is Timestamp ? v.toDate() : DateTime.now();

class AppUser {
  AppUser(this.uid, this.name, this.email, this.role);
  final String uid, name, email;
  final Role role;

  factory AppUser.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>;
    return AppUser(d.id, m['name'] ?? '', m['email'] ?? '', Role.parse(m['role']));
  }
}

class Shipment {
  Shipment(this.id, this.customerId, this.status, this.updatedAt, this.createdAt);
  final String id, customerId;
  final ShipmentStatus status;
  final DateTime updatedAt, createdAt;

  factory Shipment.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>;
    final updated = _date(m['updatedAt']);
    return Shipment(
      d.id,
      m['customerId'] ?? '',
      ShipmentStatus.parse(m['status']),
      updated,
      m['createdAt'] is Timestamp ? _date(m['createdAt']) : updated,
    );
  }
}

class ShipmentEvent {
  ShipmentEvent(this.status, this.at);
  final ShipmentStatus status;
  final DateTime at;

  factory ShipmentEvent.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>;
    return ShipmentEvent(ShipmentStatus.parse(m['status']), _date(m['at']));
  }
}

class Invoice {
  Invoice(this.id, this.shipmentNo, this.fileName, this.path, this.createdAt);
  final String id, shipmentNo, fileName, path;
  final DateTime createdAt;

  factory Invoice.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>;
    return Invoice(d.id, m['shipmentNo'] ?? '', m['fileName'] ?? '', m['path'] ?? '', _date(m['createdAt']));
  }
}
