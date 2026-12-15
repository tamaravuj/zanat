import 'package:flutter/material.dart';

import '../models/booking.dart';

extension BookingPaymentX on Booking {
  /// Kratka oznaka za značku.
  String get paymentLabel {
    if (isPaid) {
      return paymentMethod == PaymentMethod.online
          ? 'Plaćeno online'
          : 'Plaćeno u radnji';
    }
    return paymentMethod == PaymentMethod.online
        ? 'Čeka plaćanje'
        : 'Plaća se u radnji';
  }

  /// Duži opis za ekran sa detaljima.
  String get paymentDescription {
    if (isPaid) {
      return paymentMethod == PaymentMethod.online
          ? 'Plaćeno karticom online'
          : 'Plaćeno u radnji';
    }
    return paymentMethod == PaymentMethod.online
        ? 'Online plaćanje nije završeno'
        : 'Plaćaš u radnji pri dolasku';
  }
}

class PaymentBadge extends StatelessWidget {
  final Booking booking;
  const PaymentBadge(this.booking, {super.key});

  @override
  Widget build(BuildContext context) {
    final paid = booking.isPaid;
    final bg = paid ? const Color(0xFFE2EEE7) : const Color(0xFFF6EADC);
    final fg = paid ? const Color(0xFF34745A) : const Color(0xFF99622D);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            paid ? Icons.check_circle_outline : Icons.schedule,
            size: 11,
            color: fg,
          ),
          const SizedBox(width: 4),
          Text(
            booking.paymentLabel,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
