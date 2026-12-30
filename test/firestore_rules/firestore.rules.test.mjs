import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { after, before, beforeEach, describe, it } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  deleteDoc,
  doc,
  getDoc,
  setDoc,
  updateDoc,
} from 'firebase/firestore';

const projectId = 'library-seat-reservation-e3e65';
const rulesPath = resolve(import.meta.dirname, '../../firestore.rules');

let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: readFileSync(rulesPath, 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'seats', 'seat_a101'), {
      id: 'seat_a101',
      code: 'A-101',
      floorArea: '1st Floor - Center',
      hasPowerOutlet: true,
      isQuietZone: false,
      isAvailable: true,
      reservedBy: null,
    });
    await setDoc(doc(db, 'seats', 'seat_b201'), {
      id: 'seat_b201',
      code: 'B-201',
      floorArea: '2nd Floor - Window',
      hasPowerOutlet: true,
      isQuietZone: false,
      isAvailable: false,
      reservedBy: 'bob',
      reservedUntil: Timestamp.fromMillis(Date.now() + 60 * 60 * 1000),
    });
    await setDoc(doc(db, 'seats', 'seat_expired'), {
      id: 'seat_expired',
      code: 'C-301',
      floorArea: '3rd Floor - Research Area',
      hasPowerOutlet: true,
      isQuietZone: true,
      isAvailable: false,
      reservedBy: 'bob',
      reservedUntil: Timestamp.fromMillis(Date.now() - 60 * 1000),
    });
    await setDoc(doc(db, 'reservations', 'res_bob'), {
      id: 'res_bob',
      userId: 'bob',
      seatId: 'seat_b201',
      seatCode: 'B-201',
    });
    await setDoc(doc(db, 'studyNotes', 'note_bob'), {
      id: 'note_bob',
      userId: 'bob',
      isbn: '9781119320913',
      bookTitle: 'Operating System Concepts',
    });
  });
});

after(async () => {
  await testEnv.cleanup();
});

describe('firestore.rules', () => {
  it('denies access to unlisted collections by default', async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    await assertFails(getDoc(doc(aliceDb, 'adminSettings', 'config')));
    await assertFails(
      setDoc(doc(aliceDb, 'adminSettings', 'config'), { open: true }),
    );
  });

  it('allows anyone to read seats but denies unauthenticated writes', async () => {
    const unauthDb = testEnv.unauthenticatedContext().firestore();
    await assertSucceeds(getDoc(doc(unauthDb, 'seats', 'seat_a101')));
    await assertFails(
      updateDoc(doc(unauthDb, 'seats', 'seat_a101'), {
        isAvailable: false,
        reservedBy: 'anon',
      }),
    );
    await assertFails(
      setDoc(doc(unauthDb, 'seats', 'seat_new'), { code: 'Z-999' }),
    );
  });

  it('allows reserving a free seat only for self and releasing only own seat', async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    const bobDb = testEnv.authenticatedContext('bob').firestore();

    // Alice cannot spoof Bob when reserving a free seat.
    await assertFails(
      updateDoc(doc(aliceDb, 'seats', 'seat_a101'), {
        isAvailable: false,
        reservedBy: 'bob',
      }),
    );

    // Alice cannot release Bob's reserved seat.
    await assertFails(
      updateDoc(doc(aliceDb, 'seats', 'seat_b201'), {
        isAvailable: true,
        reservedBy: null,
      }),
    );

    // Alice cannot release an already-free seat.
    await assertFails(
      updateDoc(doc(aliceDb, 'seats', 'seat_a101'), {
        isAvailable: true,
        reservedBy: null,
      }),
    );

    // Alice cannot reserve a seat without reservedUntil, with null, or beyond
    // the 3-hour max booking duration (+5 min clock-skew buffer).
    await assertFails(
      updateDoc(doc(aliceDb, 'seats', 'seat_a101'), {
        isAvailable: false,
        reservedBy: 'alice',
      }),
    );
    await assertFails(
      updateDoc(doc(aliceDb, 'seats', 'seat_a101'), {
        isAvailable: false,
        reservedBy: 'alice',
        reservedUntil: null,
      }),
    );
    await assertFails(
      updateDoc(doc(aliceDb, 'seats', 'seat_a101'), {
        isAvailable: false,
        reservedBy: 'alice',
        reservedUntil: Timestamp.fromMillis(Date.now() + 24 * 60 * 60 * 1000),
      }),
    );

    // Alice can reserve a free seat for herself with a future expiry.
    await assertSucceeds(
      updateDoc(doc(aliceDb, 'seats', 'seat_a101'), {
        isAvailable: false,
        reservedBy: 'alice',
        reservedUntil: Timestamp.fromMillis(Date.now() + 60 * 60 * 1000),
      }),
    );

    // Alice can release her own reserved seat.
    await assertSucceeds(
      updateDoc(doc(aliceDb, 'seats', 'seat_a101'), {
        isAvailable: true,
        reservedBy: null,
        reservedUntil: null,
      }),
    );

    // Bob can release his own reserved seat, clearing reservedUntil.
    await assertSucceeds(
      updateDoc(doc(bobDb, 'seats', 'seat_b201'), {
        isAvailable: true,
        reservedBy: null,
        reservedUntil: null,
      }),
    );

    // Alice can reserve an expired seat held by Bob, with a future timestamp.
    await assertFails(
      updateDoc(doc(aliceDb, 'seats', 'seat_expired'), {
        isAvailable: false,
        reservedBy: 'alice',
        reservedUntil: Timestamp.fromMillis(Date.now() - 10 * 1000),
      }),
    );
    await assertSucceeds(
      updateDoc(doc(aliceDb, 'seats', 'seat_expired'), {
        isAvailable: false,
        reservedBy: 'alice',
        reservedUntil: Timestamp.fromMillis(Date.now() + 60 * 60 * 1000),
      }),
    );

    // Cannot tamper with seat metadata, unused fields, or create/delete seats.
    await assertFails(
      updateDoc(doc(aliceDb, 'seats', 'seat_a101'), { code: 'HACKED' }),
    );
    await assertFails(
      updateDoc(doc(aliceDb, 'seats', 'seat_a101'), {
        isAvailable: false,
        reservedBy: 'alice',
        currentReservationId: 'res_alice',
      }),
    );
    await assertFails(
      setDoc(doc(aliceDb, 'seats', 'seat_new'), { code: 'Z-999' }),
    );
    await assertFails(deleteDoc(doc(aliceDb, 'seats', 'seat_a101')));
  });

  it('enforces owner-only access on reservations', async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    const bobDb = testEnv.authenticatedContext('bob').firestore();
    const unauthDb = testEnv.unauthenticatedContext().firestore();

    await assertFails(getDoc(doc(unauthDb, 'reservations', 'res_bob')));
    await assertFails(
      setDoc(doc(unauthDb, 'reservations', 'res_anon'), { userId: 'anon' }),
    );

    await assertFails(getDoc(doc(aliceDb, 'reservations', 'res_bob')));
    await assertFails(
      updateDoc(doc(aliceDb, 'reservations', 'res_bob'), { status: 'cancelled' }),
    );
    await assertFails(
      updateDoc(doc(bobDb, 'reservations', 'res_bob'), { userId: 'alice' }),
    );
    await assertFails(
      setDoc(doc(aliceDb, 'reservations', 'res_spoof'), { userId: 'bob' }),
    );

    await assertSucceeds(
      updateDoc(doc(bobDb, 'reservations', 'res_bob'), {
        status: 'cancelled',
      }),
    );
    await assertSucceeds(
      setDoc(doc(aliceDb, 'reservations', 'res_alice'), {
        id: 'res_alice',
        userId: 'alice',
        seatId: 'seat_a101',
      }),
    );
    await assertSucceeds(getDoc(doc(aliceDb, 'reservations', 'res_alice')));
    await assertSucceeds(deleteDoc(doc(aliceDb, 'reservations', 'res_alice')));
  });

  it('enforces owner-only access on studyNotes', async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    const bobDb = testEnv.authenticatedContext('bob').firestore();

    await assertFails(getDoc(doc(aliceDb, 'studyNotes', 'note_bob')));
    await assertFails(
      updateDoc(doc(bobDb, 'studyNotes', 'note_bob'), { userId: 'alice' }),
    );
    await assertFails(
      setDoc(doc(aliceDb, 'studyNotes', 'note_spoof'), { userId: 'bob' }),
    );

    await assertSucceeds(
      updateDoc(doc(bobDb, 'studyNotes', 'note_bob'), {
        bookTitle: 'Revised title',
      }),
    );
    await assertSucceeds(
      setDoc(doc(aliceDb, 'studyNotes', 'note_alice'), {
        id: 'note_alice',
        userId: 'alice',
        bookTitle: 'Clean Code',
      }),
    );
    await assertSucceeds(getDoc(doc(aliceDb, 'studyNotes', 'note_alice')));
    await assertSucceeds(deleteDoc(doc(aliceDb, 'studyNotes', 'note_alice')));
  });
});
