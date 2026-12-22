// Firestore güvenlik kurallarının testleri. Emülatörde çalışır:
//   cd firestore_test && npm install && npm test
// (Java 21 ve Node 20+ gerekir.)
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { readFileSync } from 'node:fs';
import { doc, getDoc, setDoc, updateDoc, deleteDoc, writeBatch, collection, query, where, getDocs, addDoc, arrayUnion, arrayRemove, deleteField, serverTimestamp } from 'firebase/firestore';

const env = await initializeTestEnvironment({
  projectId: 'sabah-masasi-test',
  firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
});
let passed = 0, failed = 0;
async function check(name, fn) {
  try { await fn(); passed++; console.log('ok  ', name); }
  catch (e) { failed++; console.log('FAIL', name, '-', e.message.split('\n')[0]); }
}
const elif = env.authenticatedContext('elif').firestore();
const can = env.authenticatedContext('can').firestore();
const mert = env.authenticatedContext('mert').firestore();
const anon = env.unauthenticatedContext().firestore();

const group = (owner, code) => ({ name: 'Sabahçılar', code, ownerId: owner, memberIds: [owner], members: { [owner]: owner }, book: null, createdAt: 'x' });
async function create(db, owner, gid, code) {
  const b = writeBatch(db);
  b.set(doc(db, 'groups', gid), group(owner, code));
  b.set(doc(db, 'invites', code), { groupId: gid });
  await b.commit();
}

await check('kendi profilini yazar/okur', async () => { await assertSucceeds(setDoc(doc(elif, 'users/elif'), { name: 'Elif' })); await assertSucceeds(getDoc(doc(elif, 'users/elif'))); });
await check('başkasının profili okunamaz', () => assertFails(getDoc(doc(can, 'users/elif'))));
await check('girişsiz okuma yok', () => assertFails(getDoc(doc(anon, 'invites/AAAAAA'))));
await check('grup + davet kodu birlikte kurulur', () => assertSucceeds(create(elif, 'elif', 'g1', 'ABC234')));
await check('başkası adına grup kurulamaz', () => assertFails(setDoc(doc(can, 'groups/g2'), group('elif', 'XYZ234'))));
await check('başka gruba davet kodu yazılamaz', () => assertFails(setDoc(doc(can, 'invites/HACK22'), { groupId: 'g1' })));
await check('üye olmayan grubu okuyamaz', () => assertFails(getDoc(doc(can, 'groups/g1'))));
await check('davet kodu okunabilir', () => assertSucceeds(getDoc(doc(can, 'invites/ABC234'))));
await check('davet kodları listelenemez', () => assertFails(getDocs(collection(can, 'invites'))));
await check('üye olmayan grup adını değiştiremez', () => assertFails(updateDoc(doc(can, 'groups/g1'), { name: 'Benim', memberIds: arrayUnion('can') })));
await check('üye olmayan başkasını ekleyemez', () => assertFails(updateDoc(doc(can, 'groups/g1'), { memberIds: arrayUnion('mert'), 'members.mert': 'Mert' })));
await check('koda katılma: yalnızca kendini ekler', () => assertSucceeds(updateDoc(doc(can, 'groups/g1'), { memberIds: arrayUnion('can'), 'members.can': 'Can' })));
await check('katıldıktan sonra okur', () => assertSucceeds(getDoc(doc(can, 'groups/g1'))));
await check('üyelik sorgusu çalışır', async () => { const q = await assertSucceeds(getDocs(query(collection(can, 'groups'), where('memberIds', 'array-contains', 'can')))); if (q.size !== 1) throw new Error('size ' + q.size); });
await check('herkesin grupları listelenemez', () => assertFails(getDocs(collection(can, 'groups'))));
await check('davet kodu değiştirilemez', () => assertFails(updateDoc(doc(elif, 'groups/g1'), { code: 'NEW234' })));
await check('üye kitabı seçer', () => assertSucceeds(updateDoc(doc(can, 'groups/g1'), { book: { title: 'Kitap', author: '', pageCount: 100 } })));
await check('kendi skorunu yazar', () => assertSucceeds(setDoc(doc(can, 'groups/g1/scores/2026-12-22_can'), { uid: 'can', name: 'Can', day: '2026-12-22', puzzles: 2, sudokuSeconds: 300, minutes: 30, onPaper: false })));
await check('başkası adına skor yazamaz', () => assertFails(setDoc(doc(can, 'groups/g1/scores/2026-12-22_elif'), { uid: 'elif', name: 'Elif', day: '2026-12-22', puzzles: 3, sudokuSeconds: 1, minutes: 30, onPaper: false })));
await check('uydurma skor (99 bulmaca) reddedilir', () => assertFails(setDoc(doc(can, 'groups/g1/scores/2026-12-22_can'), { uid: 'can', name: 'Can', day: '2026-12-22', puzzles: 99, sudokuSeconds: 1, minutes: 30, onPaper: false })));
await check('üye olmayan skorları okuyamaz', () => assertFails(getDocs(collection(mert, 'groups/g1/scores'))));
await check('üye skorları okur', () => assertSucceeds(getDocs(query(collection(elif, 'groups/g1/scores'), where('day', '==', '2026-12-22')))));
await check('kendi sayfasını yazar', () => assertSucceeds(setDoc(doc(can, 'groups/g1/progress/can'), { name: 'Can', page: 40 })));
await check('başkasının sayfasını yazamaz', () => assertFails(setDoc(doc(can, 'groups/g1/progress/elif'), { name: 'Elif', page: 1 })));
await check('her kitapta kaldığı sayfayı yazar', async () => { await assertSucceeds(setDoc(doc(can, 'groups/g1/progress/can'), { name: 'Can', pages: { b1: 12 } }, { merge: true })); await assertSucceeds(setDoc(doc(elif, 'groups/g1/progress/elif'), { name: 'elif', pages: { b1: 3 } }, { merge: true })); });
await check('başkasının ilerlemesini silemez', () => assertFails(deleteDoc(doc(elif, 'groups/g1/progress/can'))));
const book = (extra = {}) => ({ title: 'Kürk Mantolu Madonna', authors: ['Sabahattin Ali'], pageCount: 160, thumbnailUrl: null, isbn: null, status: 'reading', addedAt: 'x', finishedAt: null, ...extra });
await check('üye rafa kitap koyar, herkes görür', async () => { await assertSucceeds(setDoc(doc(can, 'groups/g1/books/b1'), book())); await assertSucceeds(getDocs(collection(elif, 'groups/g1/books'))); });
await check('raftaki kitap ve grup özeti birlikte yazılır', async () => { const b = writeBatch(elif); b.set(doc(elif, 'groups/g1/books/b2'), book({ title: 'İnce Memed', thumbnailUrl: 'https://covers.example/1.jpg' })); b.update(doc(elif, 'groups/g1'), { book: { id: 'b2', title: 'İnce Memed', author: '', pageCount: 160 } }); await assertSucceeds(b.commit()); });
await check('üye kitabı bitirir ve kaldırır', async () => { await assertSucceeds(setDoc(doc(elif, 'groups/g1/books/b1'), book({ status: 'finished', finishedAt: 'x' }))); await assertSucceeds(deleteDoc(doc(elif, 'groups/g1/books/b1'))); });
await check('üye olmayan rafı göremez, değiştiremez', async () => { await assertFails(getDocs(collection(mert, 'groups/g1/books'))); await assertFails(setDoc(doc(mert, 'groups/g1/books/b3'), book())); await assertFails(deleteDoc(doc(mert, 'groups/g1/books/b2'))); });
await check('bozuk kitap reddedilir', async () => { for (const x of [{ title: '' }, { status: 'kayıp' }, { pageCount: -1 }, { thumbnailUrl: 'http://x' }, { fazla: 1 }]) await assertFails(setDoc(doc(can, 'groups/g1/books/b4'), book(x))); });
await check('not yazar', () => assertSucceeds(addDoc(collection(can, 'groups/g1/notes'), { uid: 'can', name: 'Can', text: 'Güzel', page: 10, bookId: 'b2', createdAt: 'x' })));
await check('başkası adına not yazamaz', () => assertFails(addDoc(collection(can, 'groups/g1/notes'), { uid: 'elif', name: 'Elif', text: 'x', page: 1, createdAt: 'x' })));
await check('üye olmayan not yazamaz', () => assertFails(addDoc(collection(mert, 'groups/g1/notes'), { uid: 'mert', name: 'Mert', text: 'x', page: 1, createdAt: 'x' })));
await check('başkasının skorunu silemez', () => assertFails(deleteDoc(doc(elif, 'groups/g1/scores/2026-12-22_can'))));
await check('ayrılırken kendi skorunu siler', async () => { await assertSucceeds(setDoc(doc(elif, 'groups/g1/scores/2026-12-22_elif'), { uid: 'elif', name: 'Elif', day: '2026-12-22', puzzles: 1, sudokuSeconds: 0, minutes: 15, onPaper: false })); await assertSucceeds(deleteDoc(doc(elif, 'groups/g1/scores/2026-12-22_elif'))); });
await check('başkasının notunu silemez', async () => { const r = await addDoc(collection(can, 'groups/g1/notes'), { uid: 'can', name: 'Can', text: 'x', page: 1, createdAt: 'x' }); await assertFails(deleteDoc(doc(elif, r.path))); });
await check('grup birden çok üyeyken silinemez', () => assertFails(deleteDoc(doc(elif, 'groups/g1'))));
const msg = (uid, name, extra = {}) => ({ uid, name, text: 'Günaydın', createdAt: serverTimestamp(), ...extra });
await check('mesaj yazar', () => assertSucceeds(setDoc(doc(can, 'groups/g1/messages/m1'), msg('can', 'Can'))));
await check('üye mesajları okur', () => assertSucceeds(getDocs(collection(elif, 'groups/g1/messages'))));
await check('üye olmayan mesajları okuyamaz', () => assertFails(getDocs(collection(mert, 'groups/g1/messages'))));
await check('üye olmayan mesaj yazamaz', () => assertFails(addDoc(collection(mert, 'groups/g1/messages'), msg('mert', 'Mert'))));
await check('başkası adına mesaj yazamaz', () => assertFails(addDoc(collection(can, 'groups/g1/messages'), msg('elif', 'elif'))));
await check('başkasının adıyla görünemez', () => assertFails(addDoc(collection(can, 'groups/g1/messages'), msg('can', 'elif'))));
await check('boş ya da çok uzun mesaj reddedilir', async () => { await assertFails(addDoc(collection(can, 'groups/g1/messages'), msg('can', 'Can', { text: '' }))); await assertFails(addDoc(collection(can, 'groups/g1/messages'), msg('can', 'Can', { text: 'x'.repeat(1001) }))); });
await check('uydurma saatli mesaj reddedilir', () => assertFails(addDoc(collection(can, 'groups/g1/messages'), msg('can', 'Can', { createdAt: new Date(2030, 1, 1) }))));
await check('mesaj değiştirilemez', () => assertFails(updateDoc(doc(can, 'groups/g1/messages/m1'), { text: 'başka' })));
await check('başkasının mesajını silemez', () => assertFails(deleteDoc(doc(elif, 'groups/g1/messages/m1'))));
await check('kendi mesajını siler', () => assertSucceeds(deleteDoc(doc(can, 'groups/g1/messages/m1'))));
await check('kendi avatarını seçer', async () => { await assertSucceeds(updateDoc(doc(can, 'groups/g1'), { 'avatars.can': '2.5.1' })); await assertSucceeds(updateDoc(doc(elif, 'groups/g1'), { 'avatars.elif': '3.0.0' })); });
await check('başkasının avatarını değiştiremez', () => assertFails(updateDoc(doc(can, 'groups/g1'), { 'avatars.elif': '1.1.1' })));
await check('bozuk avatar kodu reddedilir', () => assertFails(updateDoc(doc(can, 'groups/g1'), { 'avatars.can': 'merhaba' })));
await check('üye olmayan avatar yazamaz', () => assertFails(updateDoc(doc(mert, 'groups/g1'), { 'avatars.mert': '1.1.1' })));
const find = (uid, round, word) => ({ uid, round, word });
await check('bulduğu kelimeyi yazar', () => assertSucceeds(setDoc(doc(can, 'groups/g1/finds/1_0'), find('can', 1, 0))));
await check('bulunmuş kelime el değiştirmez', () => assertFails(setDoc(doc(elif, 'groups/g1/finds/1_0'), find('elif', 1, 0))));
await check('başkası adına kelime yazılamaz', () => assertFails(setDoc(doc(can, 'groups/g1/finds/1_1'), find('elif', 1, 1))));
await check('kimliği uymayan ya da olmayan kelime reddedilir', async () => { await assertFails(setDoc(doc(can, 'groups/g1/finds/1_2'), find('can', 1, 3))); await assertFails(setDoc(doc(can, 'groups/g1/finds/1_12'), find('can', 1, 12))); });
await check('oynanmayan tura yazılamaz', () => assertFails(setDoc(doc(can, 'groups/g1/finds/2_0'), find('can', 2, 0))));
await check('üye olmayan oyunu göremez, oynayamaz', async () => { await assertFails(getDocs(collection(mert, 'groups/g1/finds'))); await assertFails(setDoc(doc(mert, 'groups/g1/finds/1_4'), find('mert', 1, 4))); });
await check('tur atlanamaz', () => assertFails(updateDoc(doc(can, 'groups/g1'), { gameRound: 3 })));
await check('sonraki tura geçilir ve oynanır', async () => { await assertSucceeds(updateDoc(doc(can, 'groups/g1'), { gameRound: 2 })); await assertSucceeds(setDoc(doc(elif, 'groups/g1/finds/2_0'), find('elif', 2, 0))); });
await check('üye başkasını gruptan çıkaramaz', () => assertFails(updateDoc(doc(can, 'groups/g1'), { memberIds: arrayRemove('elif'), 'members.elif': deleteField() })));
await check('üye sahipliği alamaz', () => assertFails(updateDoc(doc(can, 'groups/g1'), { ownerId: 'can' })));
await check('üye başkasının adını değiştiremez', () => assertFails(updateDoc(doc(can, 'groups/g1'), { 'members.elif': 'X' })));
await check('katılan başkasının adını değiştiremez', () => assertFails(updateDoc(doc(mert, 'groups/g1'), { memberIds: arrayUnion('mert'), 'members.mert': 'Mert', 'members.elif': 'X' })));
await check('sahiplik üye olmayana devredilemez', () => assertFails(updateDoc(doc(elif, 'groups/g1'), { memberIds: arrayRemove('elif'), 'members.elif': deleteField(), ownerId: 'mert' })));
await check('kurucu ayrılır, sahiplik devredilir', () => assertSucceeds(updateDoc(doc(elif, 'groups/g1'), { memberIds: arrayRemove('elif'), 'members.elif': deleteField(), 'avatars.elif': deleteField(), ownerId: 'can' })));
await check('ayrılan artık okuyamaz', () => assertFails(getDoc(doc(elif, 'groups/g1'))));
await check('eski sahibi davet kodunu silemez', () => assertFails(deleteDoc(doc(elif, 'invites/ABC234'))));
await check('son üye başkalarının eski notlarını temizleyebilir', async () => {
  await env.withSecurityRulesDisabled(async (c) => { await setDoc(doc(c.firestore(), 'groups/g1/notes/eski'), { uid: 'elif', name: 'Elif', text: 'x', page: 1, createdAt: 'x' }); });
  await assertSucceeds(deleteDoc(doc(can, 'groups/g1/notes/eski')));
});
await check('son üye: davet kodu ve grup silinir', async () => { await assertSucceeds(deleteDoc(doc(can, 'invites/ABC234'))); await assertSucceeds(deleteDoc(doc(can, 'groups/g1'))); });

await env.cleanup();
console.log(`\n${passed} geçti, ${failed} kaldı`);
process.exit(failed ? 1 : 0);
