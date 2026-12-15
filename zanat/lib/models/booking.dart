import 'shop.dart';

enum BookingStatus { pending, upcoming, completed, cancelled }

/// Kako korisnik plaća: karticom kroz aplikaciju ili gotovinom/karticom u radnji.
enum PaymentMethod { online, inStore }

/// Da li je termin plaćen. 'paid' upisuje server (Stripe webhook) ili vlasnik radnje.
enum PaymentStatus { unpaid, paid }

class Booking {
  final String id;
  final String userId;
  final String customerName;
  final String shopId;
  final String shopName;
  final String shopImageUrl;
  final String shopAddress;
  final ShopCategory category;
  final String serviceId;
  final String serviceName;
  final DateTime dateTime;
  final int durationMinutes;
  final int price;
  final String note;
  final String code;
  final BookingStatus status;

  // --- plaćanje ---
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final DateTime? paidAt;
  final String paymentIntentId;

  const Booking({
    required this.id,
    required this.userId,
    required this.customerName,
    required this.shopId,
    required this.shopName,
    required this.shopImageUrl,
    required this.shopAddress,
    required this.category,
    required this.serviceId,
    required this.serviceName,
    required this.dateTime,
    required this.durationMinutes,
    required this.price,
    required this.code,
    this.note = '',
    this.status = BookingStatus.upcoming,
    this.paymentMethod = PaymentMethod.inStore,
    this.paymentStatus = PaymentStatus.unpaid,
    this.paidAt,
    this.paymentIntentId = '',
  });

  bool get isActive =>
      status == BookingStatus.pending || status == BookingStatus.upcoming;

  bool get isPaid => paymentStatus == PaymentStatus.paid;

  /// Korisnik je izabrao online plaćanje, ali uplata još nije stigla.
  bool get awaitsOnlinePayment =>
      isActive &&
      paymentMethod == PaymentMethod.online &&
      paymentStatus == PaymentStatus.unpaid;

  /// Vlasnik može ručno da označi naplatu samo za plaćanje u radnji.
  bool get canOwnerMarkPaid =>
      paymentMethod == PaymentMethod.inStore &&
      paymentStatus == PaymentStatus.unpaid &&
      status != BookingStatus.cancelled;

  DateTime get endTime => dateTime.add(Duration(minutes: durationMinutes));

  Booking copyWith({
    BookingStatus? status,
    PaymentMethod? paymentMethod,
    PaymentStatus? paymentStatus,
    DateTime? paidAt,
  }) => Booking(
    id: id,
    userId: userId,
    customerName: customerName,
    shopId: shopId,
    shopName: shopName,
    shopImageUrl: shopImageUrl,
    shopAddress: shopAddress,
    category: category,
    serviceId: serviceId,
    serviceName: serviceName,
    dateTime: dateTime,
    durationMinutes: durationMinutes,
    price: price,
    code: code,
    note: note,
    status: status ?? this.status,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    paymentStatus: paymentStatus ?? this.paymentStatus,
    paidAt: paidAt ?? this.paidAt,
    paymentIntentId: paymentIntentId,
  );

  /// Ono što aplikacija upisuje pri kreiranju termina.
  /// paymentStatus je UVEK 'unpaid': 'paid' sme da upiše samo server ili vlasnik.
  Map<String, dynamic> toMap() => {
    'userId': userId,
    'customerName': customerName,
    'shopId': shopId,
    'shopName': shopName,
    'shopImageUrl': shopImageUrl,
    'shopAddress': shopAddress,
    'category': category.name,
    'serviceId': serviceId,
    'serviceName': serviceName,
    'dateTime': dateTime.toIso8601String(),
    'durationMinutes': durationMinutes,
    'price': price,
    'note': note,
    'code': code,
    'status': status.name,
    'paymentMethod': paymentMethod.name,
    'paymentStatus': PaymentStatus.unpaid.name,
  };

  factory Booking.fromMap(String id, Map<String, dynamic> map) => Booking(
    id: id,
    userId: map['userId'] ?? '',
    customerName: map['customerName'] ?? '',
    shopId: map['shopId'] ?? '',
    shopName: map['shopName'] ?? '',
    shopImageUrl: map['shopImageUrl'] ?? '',
    shopAddress: map['shopAddress'] ?? '',
    category: ShopCategory.values.firstWhere(
      (c) => c.name == map['category'],
      orElse: () => ShopCategory.krojac,
    ),
    serviceId: map['serviceId'] ?? '',
    serviceName: map['serviceName'] ?? '',
    dateTime: DateTime.parse(map['dateTime']),
    durationMinutes: map['durationMinutes'] ?? 30,
    price: map['price'] ?? 0,
    note: map['note'] ?? '',
    code: map['code'] ?? '',
    status: BookingStatus.values.firstWhere(
      (s) => s.name == map['status'],
      orElse: () => BookingStatus.upcoming,
    ),
    // Stari termini nemaju ova polja: tretiraju se kao "plaća se u radnji".
    paymentMethod: PaymentMethod.values.firstWhere(
      (m) => m.name == map['paymentMethod'],
      orElse: () => PaymentMethod.inStore,
    ),
    paymentStatus: PaymentStatus.values.firstWhere(
      (s) => s.name == map['paymentStatus'],
      orElse: () => PaymentStatus.unpaid,
    ),
    paidAt: map['paidAt'] is String
        ? DateTime.tryParse(map['paidAt'] as String)
        : null,
    paymentIntentId: map['paymentIntentId'] ?? '',
  );
}
