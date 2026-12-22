// Gerçek Firebase projesine karşı uçtan uca deneme: iki geçici hesap açar,
// grup/skor/kitap kulübü işlemlerini ve kuralların engellediklerini sınar,
// sonunda oluşturduğu her şeyi siler.  Çalıştırma: node live.test.mjs
import { initializeApp, deleteApp } from 'firebase/app';
import { getAuth, createUserWithEmailAndPassword, updateProfile, deleteUser } from 'firebase/auth';
import { getFirestore, doc, setDoc, getDoc, updateDoc, deleteDoc, writeBatch, collection, query, where, getDocs, addDoc, arrayUnion, arrayRemove, deleteField } from 'firebase/firestore';

const config = {
  apiKey: 'AIzaSyCgGLwIOnbsE1XDzXvnuzX27m8WzoAdwQ4', authDomain: 'sabah-masasi.firebaseapp.com',
  projectId: 'sabah-masasi', storageBucket: 'sabah-masasi.firebasestorage.app',
  messagingSenderId: '654436321799', appId: '1:654436321799:web:ea08314843581817f238a2',
};
let passed = 0, failed = 0;
const ok = (n) => { passed++; console.log('ok  ', n); };
const bad = (n, e) => { failed++; console.log('FAIL', n, '-', (e?.code || e?.message || e)); };
async function expectOk(n, fn) { try { await fn(); ok(n); } catch (e) { bad(n, e); } }
async function expectDenied(n, fn) { try { await fn(); bad(n, 'izin verildi (reddedilmeliydi)'); } catch (e) { if (e.code === 'permission-denied') ok(n); else bad(n, e); } }

const stamp = Date.now();
async function makeUser(tag, name) {
  const app = initializeApp(config, tag);
  const auth = getAuth(app);
  const cred = await createUserWithEmailAndPassword(auth, `test.${tag}.${stamp}@sabahmasasi-test.dev`, 'TestSifre123');
  await updateProfile(cred.user, { displayName: name });
  return { app, auth, db: getFirestore(app), uid: cred.user.uid, user: cred.user, name };
}

const a = await makeUser('a', 'Test A');
ok('kayıt (Firebase Authentication)');
const b = await makeUser('b', 'Test B');
const gid = `test_${stamp}`;
const code = ('T' + stamp.toString(36).toUpperCase()).slice(0, 6).padEnd(6, 'Z');
const day = '2026-12-22';

await expectOk('profil yazılır', () => setDoc(doc(a.db, 'users', a.uid), { name: a.name, createdAt: new Date().toISOString() }));
await expectDenied('başkasının profili okunamaz', () => getDoc(doc(b.db, 'users', a.uid)));
await expectOk('grup + davet kodu kurulur', async () => {
  const batch = writeBatch(a.db);
  batch.set(doc(a.db, 'groups', gid), { name: 'Canlı test', code, ownerId: a.uid, memberIds: [a.uid], members: { [a.uid]: a.name }, book: null, createdAt: new Date().toISOString() });
  batch.set(doc(a.db, 'invites', code), { groupId: gid });
  await batch.commit();
});
await expectDenied('üye olmayan grubu okuyamaz', () => getDoc(doc(b.db, 'groups', gid)));
await expectDenied('davet kodları listelenemez', () => getDocs(collection(b.db, 'invites')));
await expectOk('davet kodu okunur ve koda katılınır', async () => {
  const inv = await getDoc(doc(b.db, 'invites', code));
  await updateDoc(doc(b.db, 'groups', inv.data().groupId), { memberIds: arrayUnion(b.uid), [`members.${b.uid}`]: b.name });
});
await expectOk('üyelik sorgusu', async () => {
  const q = await getDocs(query(collection(b.db, 'groups'), where('memberIds', 'array-contains', b.uid)));
  if (q.size !== 1) throw new Error('grup sayısı ' + q.size);
});
await expectOk('skor yazılır', () => setDoc(doc(b.db, 'groups', gid, 'scores', `${day}_${b.uid}`), { uid: b.uid, name: b.name, day, puzzles: 2, sudokuSeconds: 300, minutes: 30, onPaper: false }));
await expectDenied('başkası adına skor yazılamaz', () => setDoc(doc(b.db, 'groups', gid, 'scores', `${day}_${a.uid}`), { uid: a.uid, name: 'x', day, puzzles: 3, sudokuSeconds: 1, minutes: 1, onPaper: false }));
await expectDenied('uydurma skor reddedilir', () => setDoc(doc(b.db, 'groups', gid, 'scores', `${day}_${b.uid}`), { uid: b.uid, name: b.name, day, puzzles: 99, sudokuSeconds: 1, minutes: 1, onPaper: false }));
await expectOk('skor tablosu okunur', async () => {
  const q = await getDocs(query(collection(a.db, 'groups', gid, 'scores'), where('day', '==', day)));
  if (q.size !== 1) throw new Error('skor sayısı ' + q.size);
});
await expectOk('kitap seçilir', () => updateDoc(doc(a.db, 'groups', gid), { book: { title: 'Kürk Mantolu Madonna', author: 'Sabahattin Ali', pageCount: 160 } }));
await expectOk('kitap rafa konur', () => setDoc(doc(a.db, 'groups', gid, 'books', 'b1'), { title: 'Kürk Mantolu Madonna', authors: ['Sabahattin Ali'], pageCount: 160, thumbnailUrl: null, isbn: null, status: 'reading', addedAt: new Date().toISOString(), finishedAt: null }));
await expectOk('sayfa paylaşılır', () => setDoc(doc(b.db, 'groups', gid, 'progress', b.uid), { name: b.name, pages: { b1: 40 } }));
await expectOk('not yazılır', () => addDoc(collection(b.db, 'groups', gid, 'notes'), { uid: b.uid, name: b.name, text: 'Canlı test notu', page: 10, bookId: 'b1', createdAt: new Date().toISOString() }));
await expectDenied('davet kodu değiştirilemez', () => updateDoc(doc(a.db, 'groups', gid), { code: 'HACKED' }));

// Temizlik: uygulamadaki "ayrıl" mantığıyla.
await expectOk('B ayrılır (kendi verisini silerek)', async () => {
  for (const sub of ['scores', 'notes']) {
    const q = await getDocs(query(collection(b.db, 'groups', gid, sub), where('uid', '==', b.uid)));
    for (const d of q.docs) await deleteDoc(d.ref);
  }
  await deleteDoc(doc(b.db, 'groups', gid, 'progress', b.uid));
  await updateDoc(doc(b.db, 'groups', gid), { memberIds: arrayRemove(b.uid), [`members.${b.uid}`]: deleteField() });
});
await expectOk('son üye grubu siler', async () => {
  for (const sub of ['scores', 'books', 'progress', 'notes']) {
    const q = await getDocs(collection(a.db, 'groups', gid, sub));
    for (const d of q.docs) await deleteDoc(d.ref);
  }
  await deleteDoc(doc(a.db, 'invites', code));
  await deleteDoc(doc(a.db, 'groups', gid));
});
await expectOk('test hesapları ve profiller silinir', async () => {
  await deleteDoc(doc(a.db, 'users', a.uid));
  await deleteUser(a.user); await deleteUser(b.user);
});
await deleteApp(a.app); await deleteApp(b.app);
console.log(`\n${passed} geçti, ${failed} kaldı`);
process.exit(failed ? 1 : 0);
