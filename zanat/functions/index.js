'use strict';

/**
 * Stripe plaćanje termina (aplikacija Zanat).
 *
 * Tok:
 *  1. Aplikacija napravi dokument u bookings (paymentStatus: 'unpaid').
 *  2. createStripePayment  -> proverava korisnika, cenu čita iz kolekcije services,
 *                             pravi PaymentIntent i vraća clientSecret za PaymentSheet.
 *  3. stripeWebhook        -> Stripe javlja payment_intent.succeeded; posle provere
 *                             potpisa, iznosa i valute termin dobija paymentStatus: 'paid'.
 *  4. stripePaymentStatus  -> aplikacija pita da li je termin plaćen.
 *
 * Plaćanje u radnji ne prolazi kroz Stripe: vlasnik ručno označava termin kao naplaćen.
 */

const { onCall, onRequest, HttpsError } = require('firebase-functions/v2/https');
const { setGlobalOptions } = require('firebase-functions/v2');
const { defineSecret, defineString } = require('firebase-functions/params');
const logger = require('firebase-functions/logger');
const admin = require('firebase-admin');
const Stripe = require('stripe');

admin.initializeApp();
const db = admin.firestore();

setGlobalOptions({ region: 'us-central1', maxInstances: 5 });

// Tajni ključevi: lokalno iz functions/.secret.local, javni ključ iz functions/.env.local
const STRIPE_SECRET_KEY = defineSecret('STRIPE_SECRET_KEY');
const STRIPE_WEBHOOK_SECRET = defineSecret('STRIPE_WEBHOOK_SECRET');
const STRIPE_PUBLISHABLE_KEY = defineString('STRIPE_PUBLISHABLE_KEY');

const CURRENCY = 'rsd';
const ACTIVE_STATUSES = ['pending', 'upcoming'];

/** Cena u RSD -> iznos u parama (Stripe traži najmanju jedinicu valute). */
function toMinorUnits(priceRsd) {
  return Math.round(priceRsd * 100);
}

/**
 * Učitava termin i CENU USLUGE IZ KATALOGA (kolekcija services).
 * Cena iz dokumenta termina se ne koristi jer je upisuje aplikacija.
 */
async function loadBookingAndPrice(bookingId) {
  const bookingRef = db.collection('bookings').doc(bookingId);
  const bookingSnap = await bookingRef.get();
  if (!bookingSnap.exists) {
    throw new HttpsError('not-found', 'Termin ne postoji.');
  }
  const booking = bookingSnap.data();

  const serviceSnap = await db.collection('services').doc(booking.serviceId).get();
  if (!serviceSnap.exists) {
    throw new HttpsError('not-found', 'Usluga ne postoji.');
  }
  const service = serviceSnap.data();
  if (service.shopId !== booking.shopId) {
    throw new HttpsError('failed-precondition', 'Usluga ne pripada radnji.');
  }
  const price = Number(service.price);
  if (!Number.isInteger(price) || price <= 0) {
    throw new HttpsError('failed-precondition', 'Cena usluge nije ispravna.');
  }
  return { bookingRef, booking, price };
}

function requireAuth(request) {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Prijavi se da bi platio termin.');
  }
  return request.auth.uid;
}

function requireBookingId(request) {
  const bookingId = request.data && request.data.bookingId;
  if (typeof bookingId !== 'string' || bookingId.length === 0) {
    throw new HttpsError('invalid-argument', 'Nedostaje bookingId.');
  }
  return bookingId;
}

// ---------------------------------------------------------------------------
// 1) createStripePayment
// ---------------------------------------------------------------------------
exports.createStripePayment = onCall(
  { secrets: [STRIPE_SECRET_KEY] },
  async (request) => {
    const uid = requireAuth(request);
    const bookingId = requireBookingId(request);

    const { booking, price } = await loadBookingAndPrice(bookingId);

    if (booking.userId !== uid) {
      throw new HttpsError('permission-denied', 'Ovo nije tvoj termin.');
    }
    if (!ACTIVE_STATUSES.includes(booking.status)) {
      throw new HttpsError('failed-precondition', 'Termin više nije aktivan.');
    }
    if (booking.paymentStatus === 'paid') {
      return { alreadyPaid: true };
    }

    const amount = toMinorUnits(price);
    const stripe = new Stripe(STRIPE_SECRET_KEY.value());

    // idempotencyKey: ako korisnik zatvori formu i pokuša opet, dobija isti PaymentIntent
    // (nema duplih naplata za isti termin i iznos).
    const intent = await stripe.paymentIntents.create(
      {
        amount,
        currency: CURRENCY,
        automatic_payment_methods: { enabled: true },
        description: `Zanat ${booking.code} - ${booking.serviceName}`,
        metadata: {
          bookingId,
          userId: booking.userId,
          shopId: booking.shopId,
        },
      },
      { idempotencyKey: `booking-${bookingId}-${amount}` }
    );

    return {
      clientSecret: intent.client_secret,
      publishableKey: STRIPE_PUBLISHABLE_KEY.value(),
      paymentIntentId: intent.id,
      amount,
      currency: CURRENCY,
      status: intent.status, // 'succeeded' / 'processing' => aplikacija samo čeka webhook
    };
  }
);

// ---------------------------------------------------------------------------
// 2) stripeWebhook
// ---------------------------------------------------------------------------

/** Upisuje plaćanje u termin. Bezbedno za ponavljanje (idempotentno). */
async function markBookingPaid(intent) {
  const bookingId = intent.metadata && intent.metadata.bookingId;
  if (!bookingId) {
    throw new HttpsError('invalid-argument', 'PaymentIntent nema bookingId.');
  }

  const bookingRef = db.collection('bookings').doc(bookingId);

  return db.runTransaction(async (tx) => {
    const bookingSnap = await tx.get(bookingRef);
    if (!bookingSnap.exists) {
      throw new HttpsError('not-found', 'Termin ne postoji.');
    }
    const booking = bookingSnap.data();

    const serviceSnap = await tx.get(db.collection('services').doc(booking.serviceId));
    if (!serviceSnap.exists) {
      throw new HttpsError('not-found', 'Usluga ne postoji.');
    }
    const price = Number(serviceSnap.data().price);
    const expected = toMinorUnits(price);

    // Provera: referenca, iznos i valuta moraju da se poklapaju.
    if (booking.userId !== intent.metadata.userId) {
      throw new HttpsError('failed-precondition', 'Korisnik se ne poklapa.');
    }
    if (
      intent.currency !== CURRENCY ||
      intent.amount !== expected ||
      intent.amount_received !== expected
    ) {
      throw new HttpsError('failed-precondition', 'Iznos ili valuta se ne poklapaju.');
    }

    // Ponovljeno obaveštenje: ništa se ne menja.
    if (booking.paymentStatus === 'paid') {
      return 'already-paid';
    }

    tx.update(bookingRef, {
      paymentStatus: 'paid',
      paymentMethod: 'online',
      paymentIntentId: intent.id,
      amountPaid: price,
      paidAt: new Date().toISOString(),
    });
    return 'paid';
  });
}

exports.stripeWebhook = onRequest(
  { secrets: [STRIPE_SECRET_KEY, STRIPE_WEBHOOK_SECRET] },
  async (req, res) => {
    if (req.method !== 'POST') {
      res.status(405).send('Method Not Allowed');
      return;
    }

    const stripe = new Stripe(STRIPE_SECRET_KEY.value());

    // 1. provera potpisa (rawBody je neizmenjeno telo zahteva)
    let event;
    try {
      event = stripe.webhooks.constructEvent(
        req.rawBody,
        req.headers['stripe-signature'],
        STRIPE_WEBHOOK_SECRET.value()
      );
    } catch (err) {
      logger.warn('Neispravan Stripe potpis', err.message);
      res.status(400).send('Invalid signature');
      return;
    }

    // 2. interesuje nas samo uspešno plaćanje
    if (event.type !== 'payment_intent.succeeded') {
      res.status(200).json({ received: true, ignored: event.type });
      return;
    }

    // 3. upis u bazu
    try {
      const outcome = await markBookingPaid(event.data.object);
      logger.info('payment_intent.succeeded', { id: event.data.object.id, outcome });
      res.status(200).json({ received: true, outcome });
    } catch (err) {
      const permanent =
        err instanceof HttpsError &&
        ['not-found', 'failed-precondition', 'invalid-argument'].includes(err.code);
      if (permanent) {
        // Ponavljanje ne bi pomoglo: zabeleži i potvrdi prijem (zahteva ručnu proveru).
        logger.error('Plaćanje nije moglo da se poveže sa terminom', err.message);
        res.status(200).json({ received: true, error: err.code });
        return;
      }
      logger.error('Greška pri upisu plaćanja', err);
      res.status(500).send('Internal error'); // Stripe će ponoviti slanje
    }
  }
);

// ---------------------------------------------------------------------------
// 3) stripePaymentStatus
// ---------------------------------------------------------------------------
exports.stripePaymentStatus = onCall(async (request) => {
  const uid = requireAuth(request);
  const bookingId = requireBookingId(request);

  const snap = await db.collection('bookings').doc(bookingId).get();
  if (!snap.exists) {
    throw new HttpsError('not-found', 'Termin ne postoji.');
  }
  const booking = snap.data();
  if (booking.userId !== uid) {
    throw new HttpsError('permission-denied', 'Ovo nije tvoj termin.');
  }

  return {
    paymentStatus: booking.paymentStatus || 'unpaid',
    paymentMethod: booking.paymentMethod || 'inStore',
  };
});