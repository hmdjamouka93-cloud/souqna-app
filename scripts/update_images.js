const { initializeApp, cert } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const sa = require('/root/firebase-key/key.json');
initializeApp({ credential: cert(sa) });
const db = getFirestore();

async function run() {
  const c = db.collection('SubCategories');
  const r = await c.where('name', '==', 'ريدمي').get();
  r.forEach(async d => { await d.ref.update({image: 'https://raw.githubusercontent.com/hmdjamouka93-cloud/souqna-app/main/images/redmi.jpg'}); console.log('Redmi OK'); });
  
  const t = await c.where('name', '==', 'تابليت').get();
  t.forEach(async d => { await d.ref.update({image: 'https://raw.githubusercontent.com/hmdjamouka93-cloud/souqna-app/main/images/tablet.jpg'}); console.log('Tablet OK'); });
}
run();
