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
