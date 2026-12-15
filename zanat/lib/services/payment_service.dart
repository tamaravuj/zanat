import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

enum OnlinePaymentResult { paid, processing, cancelled, failed }

class OnlinePaymentOutcome {
  final OnlinePaymentResult result;
  final String message;

  const OnlinePaymentOutcome(this.result, this.message);

  bool get isPaid => result == OnlinePaymentResult.paid;
}

/// Online plaćanje termina preko Stripe PaymentSheet-a.
class PaymentService {
  PaymentService._();

  static final PaymentService instance = PaymentService._();

  FirebaseFunctions get _functions => FirebaseFunctions.instance;

  Future<OnlinePaymentOutcome> payBooking(String bookingId) async {
    try {
      debugPrint('STRIPE 1: Pozivam createStripePayment za $bookingId');

      // 1. Server proverava termin i pravi PaymentIntent.
      final result = await _functions.httpsCallable('createStripePayment').call(
        {'bookingId': bookingId},
      );

      debugPrint('STRIPE 2: Firebase funkcija odgovorila: ${result.data}');

      final payment = Map<String, dynamic>.from(result.data as Map);

      if (payment['alreadyPaid'] == true) {
        return const OnlinePaymentOutcome(
          OnlinePaymentResult.paid,
          'Termin je već plaćen.',
        );
      }

      final status = payment['status'] as String?;

      if (status == 'succeeded' || status == 'processing') {
        debugPrint('STRIPE: Plaćanje je već u obradi.');
        return _waitForPaid(bookingId);
      }

      final publishableKey = payment['publishableKey'] as String?;
      final clientSecret = payment['clientSecret'] as String?;

      if (publishableKey == null || publishableKey.isEmpty) {
        throw Exception('Firebase nije vratio Stripe publishableKey.');
      }

      if (clientSecret == null || clientSecret.isEmpty) {
        throw Exception('Firebase nije vratio clientSecret.');
      }

      // 2. Podešavanje Stripe-a.
      debugPrint('STRIPE 3: Podešavam Stripe.');

      Stripe.publishableKey = publishableKey;
      await Stripe.instance.applySettings();

      // 3. Inicijalizacija PaymentSheet-a.
      debugPrint('STRIPE 4: Inicijalizujem PaymentSheet.');

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'Zanat',
        ),
      );

      // 4. Otvaranje ekrana za unos kartice.
      debugPrint('STRIPE 5: Otvaram ekran za karticu.');

      await Stripe.instance.presentPaymentSheet();

      debugPrint('STRIPE 6: PaymentSheet je uspešno zatvoren.');

      // 5. Čekamo da webhook potvrdi uplatu.
      return _waitForPaid(bookingId);
    } on StripeException catch (e) {
      if (e.error.code == FailureCode.Canceled) {
        debugPrint('STRIPE: Korisnik je otkazao plaćanje.');

        return const OnlinePaymentOutcome(
          OnlinePaymentResult.cancelled,
          'Plaćanje je otkazano. Termin je rezervisan, a možeš ga platiti '
          'kasnije u "Moji termini" ili u radnji.',
        );
      }

      debugPrint('STRIPE GREŠKA: ${e.error.localizedMessage}');

      return OnlinePaymentOutcome(
        OnlinePaymentResult.failed,
        e.error.localizedMessage ?? 'Plaćanje nije uspelo. Pokušaj ponovo.',
      );
    } on FirebaseFunctionsException catch (e) {
      debugPrint('FIREBASE FUNCTIONS GREŠKA: ${e.code} ${e.message}');

      return OnlinePaymentOutcome(
        OnlinePaymentResult.failed,
        e.message ?? 'Plaćanje trenutno nije dostupno.',
      );
    } catch (e, stackTrace) {
      debugPrint('STRIPE NEPOZNATA GREŠKA: $e');
      debugPrint('$stackTrace');

      return OnlinePaymentOutcome(
        OnlinePaymentResult.failed,
        'Plaćanje nije uspelo: $e',
      );
    }
  }

  /// Proverava da li je webhook upisao uspešno plaćanje.
  Future<OnlinePaymentOutcome> _waitForPaid(String bookingId) async {
    debugPrint('STRIPE: Čekam potvrdu webhook-a.');

    for (var i = 0; i < 10; i++) {
      try {
        final result = await _functions
            .httpsCallable('stripePaymentStatus')
            .call({'bookingId': bookingId});

        final data = Map<String, dynamic>.from(result.data as Map);

        debugPrint('STRIPE STATUS: ${data['paymentStatus']}');

        if (data['paymentStatus'] == 'paid') {
          return const OnlinePaymentOutcome(
            OnlinePaymentResult.paid,
            'Plaćanje je uspešno.',
          );
        }
      } catch (e) {
        debugPrint('GREŠKA PROVERE STATUSA: $e');
      }

      await Future<void>.delayed(const Duration(seconds: 1));
    }

    return const OnlinePaymentOutcome(
      OnlinePaymentResult.processing,
      'Plaćanje se obrađuje. Status će se osvežiti za nekoliko trenutaka.',
    );
  }
}
