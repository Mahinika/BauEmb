import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import assert from 'node:assert/strict';
import test from 'node:test';
import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from '@firebase/rules-unit-testing';
import {
  deleteDoc,
  doc,
  getDoc,
  setDoc,
  Timestamp,
} from 'firebase/firestore';

const __dirname = dirname(fileURLToPath(import.meta.url));
const rules = readFileSync(join(__dirname, '..', 'firestore.rules'), 'utf8');

const projectId = 'bauemb-rules-test';
const databaseId = 'bauemb';

let testEnv;

test.before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId,
    firestore: { rules, host: '127.0.0.1', port: 8080 },
  });
});

test.after(async () => {
  await testEnv.cleanup();
});

function now() {
  return Timestamp.fromDate(new Date());
}

function sampleArticle() {
  return {
    supplier: 'rajapack',
    sku: 'ART1',
    name: 'Kartong',
    productUrl: null,
    unit: 'piece',
    piecesPerPallet: null,
    unitPriceExVat: null,
    priceUnitLabel: null,
    targetQuantity: 10,
    sortOrder: 0,
    notes: null,
    manualOrder: false,
    updatedAt: now(),
  };
}

async function seedTeam({ teamId, ownerUid, joinCode, memberUid }) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore(databaseId);
    await setDoc(doc(db, 'teams', teamId), {
      name: 'Testlager',
      ownerUid,
      joinCode,
      updatedAt: now(),
    });
    await setDoc(doc(db, 'joinCodes', joinCode), { teamId });
    await setDoc(doc(db, 'teams', teamId, 'members', memberUid), {
      displayName: 'Owner',
      joinedAt: now(),
    });
    await setDoc(doc(db, 'users', memberUid), { teamId });
  });
}

test('member can read team articles', async () => {
  const teamId = 'team-a';
  const owner = 'owner-uid';
  const code = 'JOIN1234';
  await seedTeam({ teamId, ownerUid: owner, joinCode: code, memberUid: owner });

  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore(databaseId);
    await setDoc(doc(db, 'teams', teamId, 'articles', 'art1'), sampleArticle());
  });

  const memberDb = testEnv.authenticatedContext(owner).firestore(databaseId);
  await assertSucceeds(getDoc(doc(memberDb, 'teams', teamId, 'articles', 'art1')));
});

test('non-member cannot read team articles', async () => {
  const teamId = 'team-b';
  const owner = 'owner-b';
  const code = 'JOIN5678';
  await seedTeam({ teamId, ownerUid: owner, joinCode: code, memberUid: owner });

  const strangerDb = testEnv.authenticatedContext('stranger').firestore(databaseId);
  await assertFails(getDoc(doc(strangerDb, 'teams', teamId, 'articles', 'art1')));
});

test('join with wrong code is denied', async () => {
  const teamId = 'team-c';
  const owner = 'owner-c';
  const code = 'GOODCODE';
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore(databaseId);
    await setDoc(doc(db, 'teams', teamId), {
      name: 'Lager',
      ownerUid: owner,
      joinCode: code,
      updatedAt: now(),
    });
    await setDoc(doc(db, 'joinCodes', code), { teamId });
    await setDoc(doc(db, 'teams', teamId, 'members', owner), {
      displayName: 'Owner',
      joinedAt: now(),
    });
  });

  const joinerDb = testEnv.authenticatedContext('joiner').firestore(databaseId);
  await assertFails(
    setDoc(doc(joinerDb, 'teams', teamId, 'members', 'joiner'), {
      displayName: 'Kollega',
      joinedAt: now(),
      joinCode: 'BADCODE',
    }),
  );
});

test('join with correct code succeeds', async () => {
  const teamId = 'team-d';
  const owner = 'owner-d';
  const code = 'TEAMJOIN';
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore(databaseId);
    await setDoc(doc(db, 'teams', teamId), {
      name: 'Lager',
      ownerUid: owner,
      joinCode: code,
      updatedAt: now(),
    });
    await setDoc(doc(db, 'joinCodes', code), { teamId });
    await setDoc(doc(db, 'teams', teamId, 'members', owner), {
      displayName: 'Owner',
      joinedAt: now(),
    });
  });

  const joinerDb = testEnv.authenticatedContext('joiner-d').firestore(databaseId);
  await assertSucceeds(
    setDoc(doc(joinerDb, 'teams', teamId, 'members', 'joiner-d'), {
      displayName: 'Kollega',
      joinedAt: now(),
      joinCode: code,
    }),
  );
  await assertSucceeds(
    setDoc(doc(joinerDb, 'users', 'joiner-d'), { teamId }),
  );
});

// ---------------------------------------------------------------------------
// Client flow coverage.
//
// The tests above write documents one by one with the admin-disabled context.
// The app writes in a specific order, and some of its reads happen through the
// rules (`exists()` / `get()`). These tests pin the order the client relies on.
// ---------------------------------------------------------------------------

test('non-member cannot read the team document', async () => {
  const teamId = 'team-e';
  const owner = 'owner-e';
  const code = 'JOINCODE';
  await seedTeam({ teamId, ownerUid: owner, joinCode: code, memberUid: owner });

  const strangerDb = testEnv.authenticatedContext('stranger-e').firestore(databaseId);
  // The client must therefore resolve a team through joinCodes only, never by
  // reading teams/{id} before joining (see TeamRepository.joinTeam).
  await assertFails(getDoc(doc(strangerDb, 'teams', teamId)));
});

test('owner without a member document can still read the team', async () => {
  // En avbruten migrering kan lämna users/{uid}.teamId pekande på ett lager
  // där medlemsraden aldrig skrevs. Ägaren får inte låsas ute: klienten lagar
  // raden själv, men läsningarna måste fungera redan innan dess.
  const teamId = 'team-g';
  const owner = 'owner-g';
  const code = 'OWNER123';
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore(databaseId);
    await setDoc(doc(db, 'teams', teamId), {
      name: 'Eget lager',
      ownerUid: owner,
      joinCode: code,
      updatedAt: now(),
    });
    await setDoc(doc(db, 'users', owner), { teamId });
    await setDoc(doc(db, 'teams', teamId, 'articles', 'art-g'), sampleArticle());
  });

  const ownerDb = testEnv.authenticatedContext(owner).firestore(databaseId);
  await assertSucceeds(getDoc(doc(ownerDb, 'teams', teamId)));
  await assertSucceeds(getDoc(doc(ownerDb, 'teams', teamId, 'articles', 'art-g')));
  // Ägaren får skriva tillbaka sin egen medlemsrad utan inbjudningskod.
  await assertSucceeds(
    setDoc(doc(ownerDb, 'teams', teamId, 'members', owner), {
      displayName: 'Owner',
      joinedAt: now(),
    }),
  );
});

test('owner can create a team in the order the client uses', async () => {
  const teamId = 'team-f';
  const owner = 'owner-f';
  const code = 'NEWTEAM1';
  const db = testEnv.authenticatedContext(owner).firestore(databaseId);

  // 1. team document: ownerUid must be the caller.
  await assertSucceeds(
    setDoc(doc(db, 'teams', teamId), {
      name: 'Nytt lager',
      ownerUid: owner,
      joinCode: code,
      updatedAt: now(),
    }),
  );
  // 2. member document: the owner may add themselves without a code.
  await assertSucceeds(
    setDoc(doc(db, 'teams', teamId, 'members', owner), {
      displayName: 'Owner',
      joinedAt: now(),
    }),
  );
  // 3. join code: requires the committed team document (isTeamOwner).
  await assertSucceeds(setDoc(doc(db, 'joinCodes', code), { teamId }));
  // 4. user profile: requires the committed member document.
  await assertSucceeds(setDoc(doc(db, 'users', owner), { teamId }));
});

test('user profile cannot point at a team the user has not joined', async () => {
  const teamId = 'team-g';
  const owner = 'owner-g';
  await seedTeam({
    teamId,
    ownerUid: owner,
    joinCode: 'TEAMCODE',
    memberUid: owner,
  });

  const strangerDb = testEnv.authenticatedContext('stranger-g').firestore(databaseId);
  // This is why joinTeam writes the member document first and the profile
  // second instead of batching them.
  await assertFails(setDoc(doc(strangerDb, 'users', 'stranger-g'), { teamId }));
  await assertSucceeds(
    setDoc(doc(strangerDb, 'teams', teamId, 'members', 'stranger-g'), {
      displayName: 'Kollega',
      joinedAt: now(),
      joinCode: 'TEAMCODE',
    }),
  );
  await assertSucceeds(
    setDoc(doc(strangerDb, 'users', 'stranger-g'), { teamId }),
  );
});

test('legacy article without the price fields is rejected', async () => {
  const teamId = 'team-h';
  const owner = 'owner-h';
  await seedTeam({
    teamId,
    ownerUid: owner,
    joinCode: 'LEGACY01',
    memberUid: owner,
  });

  const db = testEnv.authenticatedContext(owner).firestore(databaseId);
  const legacy = sampleArticle();
  delete legacy.unitPriceExVat;
  delete legacy.priceUnitLabel;

  // Documents written before 1.0.2 look like this; migrateLegacyPersonalData
  // fills the defaults in before copying, otherwise the copy fails.
  await assertFails(setDoc(doc(db, 'teams', teamId, 'articles', 'old1'), legacy));
});

test('migrated article with filled defaults is accepted', async () => {
  const teamId = 'team-i';
  const owner = 'owner-i';
  await seedTeam({
    teamId,
    ownerUid: owner,
    joinCode: 'LEGACY02',
    memberUid: owner,
  });

  const db = testEnv.authenticatedContext(owner).firestore(databaseId);
  await assertSucceeds(
    setDoc(doc(db, 'teams', teamId, 'articles', 'migrated'), {
      ...sampleArticle(),
      orderedAt: null,
      orderedBy: null,
    }),
  );
});

test('a member cannot remove themselves or leave the team', async () => {
  const teamId = 'team-j';
  const owner = 'owner-j';
  const member = 'member-j';
  await seedTeam({
    teamId,
    ownerUid: owner,
    joinCode: 'TEAMJ001',
    memberUid: owner,
  });
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore(databaseId);
    await setDoc(doc(db, 'teams', teamId, 'members', member), {
      displayName: 'Medlem',
      joinedAt: now(),
    });
  });

  const memberDb = testEnv.authenticatedContext(member).firestore(databaseId);
  // Known gap: members have no "leave team" path yet. Documented in the README
  // so the behaviour is a decision rather than an accident.
  await assertFails(deleteDoc(doc(memberDb, 'teams', teamId, 'members', member)));

  const ownerDb = testEnv.authenticatedContext(owner).firestore(databaseId);
  await assertSucceeds(deleteDoc(doc(ownerDb, 'teams', teamId, 'members', member)));
});

// ---------------------------------------------------------------------------
// Session tombstones ("Rensa gamla inventeringar").
//
// The client deletes a whole inventory session by writing a tombstone to
// teams/{teamId}/sessionTombstones/{sessionId} and then deleting the session
// document. Without the tombstone the next merge would pull the session back
// from the server, so this block must stay allowed.
// ---------------------------------------------------------------------------

test('member can write a session tombstone and delete the session', async () => {
  const teamId = 'team-k';
  const owner = 'owner-k';
  await seedTeam({
    teamId,
    ownerUid: owner,
    joinCode: 'TEAMK001',
    memberUid: owner,
  });

  const memberDb = testEnv.authenticatedContext(owner).firestore(databaseId);
  await assertSucceeds(
    setDoc(doc(memberDb, 'teams', teamId, 'sessionTombstones', 'sess-1'), {
      kind: 'session',
      deletedAt: now(),
    }),
  );
  await assertSucceeds(deleteDoc(doc(memberDb, 'teams', teamId, 'sessions', 'sess-1')));
});

test('session tombstone with the wrong kind is denied', async () => {
  const teamId = 'team-l';
  const owner = 'owner-l';
  await seedTeam({
    teamId,
    ownerUid: owner,
    joinCode: 'TEAML001',
    memberUid: owner,
  });

  const memberDb = testEnv.authenticatedContext(owner).firestore(databaseId);
  await assertFails(
    setDoc(doc(memberDb, 'teams', teamId, 'sessionTombstones', 'sess-2'), {
      kind: 'article',
      deletedAt: now(),
    }),
  );
  // Tombstones are append-only, exactly like the article ones.
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore(databaseId);
    await setDoc(doc(db, 'teams', teamId, 'sessionTombstones', 'sess-3'), {
      kind: 'session',
      deletedAt: now(),
    });
  });
  await assertFails(
    deleteDoc(doc(memberDb, 'teams', teamId, 'sessionTombstones', 'sess-3')),
  );
});

test('non-member cannot write a session tombstone', async () => {
  const teamId = 'team-m';
  const owner = 'owner-m';
  await seedTeam({
    teamId,
    ownerUid: owner,
    joinCode: 'TEAMM001',
    memberUid: owner,
  });

  const strangerDb = testEnv.authenticatedContext('stranger-m').firestore(databaseId);
  await assertFails(
    setDoc(doc(strangerDb, 'teams', teamId, 'sessionTombstones', 'sess-4'), {
      kind: 'session',
      deletedAt: now(),
    }),
  );
});
