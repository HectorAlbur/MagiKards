const { test } = require('node:test');
const assert = require('node:assert/strict');
const { documentId, pagination, payload } = require('../validation');
test('identificadores válidos y no válidos',()=>{
  assert.equal(documentId('abc-123'),'abc-123');
  for(const v of ['','..','a/b','__x__',null]) assert.throws(()=>documentId(v));
});
test('paginación',()=>{
  assert.deepEqual(pagination({}),{limit:20,cursor:null});
  assert.deepEqual(pagination({limit:'100',cursor:'xyz'}),{limit:100,cursor:'xyz'});
  for(const v of ['0','101','2.5',['2','3']]) assert.throws(()=>pagination({limit:v}));
});
test('JSON flexible y validación de estructuras',()=>{
  const x={nombre:'Prueba',precio:100,detalle:{activo:true},tags:['a','b']};
  assert.equal(payload(x),x);
  for(const v of [null,[],{}, {x:[[1]]}, JSON.parse('{"__proto__":{}}'),{x:Infinity}]) assert.throws(()=>payload(v));
});
