// Exclusivamente para el emulador local; jamás conecta a producción.
if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
  console.error('Ejecuta con FIRESTORE_EMULATOR_HOST=127.0.0.1:8080'); process.exit(1);
}
const {initializeApp}=require('firebase-admin/app');
const {getFirestore}=require('firebase-admin/firestore');
const {validateModel}=require('./model-validation');
const fixtures=require('./fixtures.json');
initializeApp({projectId:'demo-crud-ios'});
const db=getFirestore();
(async()=>{
  const batch=db.batch();
  for(const [collection,docs] of Object.entries(fixtures)) {
    for(const [id,fields] of Object.entries(docs)) {
      validateModel(collection,fields);
      const ref=db.collection(collection).doc(id);
      if (!(await ref.get()).exists) batch.create(ref,fields);
    }
  }
  await batch.commit(); console.log('Datos ficticios inicializados en el emulador.');
})().catch(e=>{console.error(e);process.exitCode=1;});
