const {test}=require('node:test');
const assert=require('node:assert/strict');
const {validateModel}=require('../model-validation');
const fixtures=require('../fixtures.json');
for(const [collection,docs] of Object.entries(fixtures)) {
 test(`Esquema de ${collection}`,()=>{
  for(const doc of Object.values(docs)) assert.equal(validateModel(collection,doc),doc);
  const doc=Object.values(docs)[0];
  assert.throws(()=>validateModel(collection,{...doc,campoNoPermitido:1}));
  assert.throws(()=>validateModel(collection,{}));
 });
}
test('Precio y stock inválidos',()=>{
 const doc=fixtures.productos['demo-producto'];
 for(const patch of [{stock:-1},{precioCentavos:1.5},{tipo:'otro'}]) assert.throws(()=>validateModel('productos',{...doc,...patch}));
});
test('Total de pedido incoherente',()=>assert.throws(()=>validateModel('pedidos',{...fixtures.pedidos['demo-pedido'],totalCentavos:1})));
