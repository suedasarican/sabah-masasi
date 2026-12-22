// Kullanım: node cleanup.mjs eposta_listesi.txt
// emails.txt'deki deneme hesaplarını (şifre TestSifre123) ve gruplarını siler.
import { initializeApp, deleteApp } from 'firebase/app';
import { getAuth, signInWithEmailAndPassword, deleteUser } from 'firebase/auth';
import { getFirestore, doc, getDocs, deleteDoc, updateDoc, collection, query, where, arrayRemove, deleteField } from 'firebase/firestore';
import fs from 'fs';
const config = { apiKey: 'AIzaSyCgGLwIOnbsE1XDzXvnuzX27m8WzoAdwQ4', authDomain: 'sabah-masasi.firebaseapp.com', projectId: 'sabah-masasi', appId: '1:654436321799:web:ea08314843581817f238a2' };
const file = process.argv[2];
const emails = [...new Set(fs.readFileSync(file, 'utf8').split('\n').filter(Boolean))];
let i = 0, removed = 0;
for (const email of emails) {
  const app = initializeApp(config, 'c' + i++);
  const auth = getAuth(app), db = getFirestore(app);
  try {
    const { user } = await signInWithEmailAndPassword(auth, email, 'TestSifre123');
    const groups = await getDocs(query(collection(db, 'groups'), where('memberIds', 'array-contains', user.uid)));
    for (const g of groups.docs) {
      const last = (g.data().memberIds || []).length <= 1;
      for (const sub of ['scores', 'books', 'progress', 'notes', 'messages', 'finds']) {
        const q = last ? collection(db, 'groups', g.id, sub)
          : ['progress', 'books'].includes(sub) ? null : query(collection(db, 'groups', g.id, sub), where('uid', '==', user.uid));
        if (q) for (const d of (await getDocs(q)).docs) await deleteDoc(d.ref);
      }
      if (last) { await deleteDoc(doc(db, 'invites', g.data().code)); await deleteDoc(g.ref); }
      else { await deleteDoc(doc(db, 'groups', g.id, 'progress', user.uid)); await updateDoc(g.ref, { memberIds: arrayRemove(user.uid), [`members.${user.uid}`]: deleteField() }); }
    }
    await deleteDoc(doc(db, 'users', user.uid));
    await deleteUser(user);
    removed++; console.log('silindi:', email, `(${groups.size} grup)`);
  } catch (e) {
    console.log(e.code === 'auth/invalid-credential' || e.code === 'auth/user-not-found' ? 'zaten yok: ' + email : 'HATA ' + email + ' ' + (e.code || e.message));
  }
  await deleteApp(app);
}
console.log(`${removed} hesap temizlendi`);
process.exit(0);
