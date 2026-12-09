const { test } = require('node:test');
const assert = require('node:assert/strict');
const { validateModel } = require('../model-validation');
const { ENVIO_CENTAVOS, normalizeCartItems, normalizeMetodo, buildOrder, buildPayment } = require('../checkout');
const { profileFromBody } = require('../me');
const fixtures = require('../fixtures.json');

const productsById = {
  'demo-producto': { ...fixtures.productos['demo-producto'] },
  'demo-sobre': { ...fixtures.productos['demo-sobre'] },
};

test('el carrito une productos repetidos y valida cantidades', () => {
  assert.deepEqual(
    normalizeCartItems([{ productoId: 'a', cantidad: 1 }, { productoId: 'a', cantidad: 2 }, { productoId: 'b', cantidad: 1 }]),
    [{ productoId: 'a', cantidad: 3 }, { productoId: 'b', cantidad: 1 }]);
  assert.deepEqual(normalizeCartItems([]), []);
  for (const bad of [null, 'x', [{ productoId: 'a', cantidad: 0 }], [{ productoId: '', cantidad: 1 }], [{ productoId: 'a/b', cantidad: 1 }], [{ productoId: 'a', cantidad: 1.5 }]]) {
    assert.throws(() => normalizeCartItems(bad));
  }
});

test('el pedido calcula total con envío y pasa la validación del modelo', () => {
  const { pedido, stockUpdates } = buildOrder({
    usuarioId: 'uid-1',
    cartItems: [{ productoId: 'demo-producto', cantidad: 2 }, { productoId: 'demo-sobre', cantidad: 1 }],
    productsById,
    fecha: '2026-12-09T18:00:00.000Z',
  });
  assert.equal(pedido.totalCentavos, 2 * 15000 + 9900 + ENVIO_CENTAVOS);
  assert.equal(pedido.estado, 'confirmado');
  assert.deepEqual(stockUpdates, [{ productoId: 'demo-producto', stock: 6 }, { productoId: 'demo-sobre', stock: 7 }]);
  assert.equal(validateModel('pedidos', pedido), pedido);

  const pago = buildPayment({ pedidoId: 'abcdefghijk', totalCentavos: pedido.totalCentavos, metodo: 'simulado' });
  assert.equal(pago.referencia, 'SIM-ABCDEFGH');
  assert.equal(validateModel('pagos', pago), pago);
});

test('el checkout rechaza carrito vacío, sin stock o producto inactivo', () => {
  const base = { usuarioId: 'u', fecha: 'hoy', productsById };
  assert.throws(() => buildOrder({ ...base, cartItems: [] }), { code: 'EMPTY_CART' });
  assert.throws(() => buildOrder({ ...base, cartItems: [{ productoId: 'demo-producto', cantidad: 9 }] }), { code: 'INSUFFICIENT_STOCK' });
  assert.throws(() => buildOrder({ ...base, cartItems: [{ productoId: 'no-existe', cantidad: 1 }] }), { code: 'PRODUCT_UNAVAILABLE' });
  const inactive = { ...productsById, 'demo-sobre': { ...productsById['demo-sobre'], activo: false } };
  assert.throws(() => buildOrder({ ...base, productsById: inactive, cartItems: [{ productoId: 'demo-sobre', cantidad: 1 }] }), { code: 'PRODUCT_UNAVAILABLE' });
});

test('método de pago', () => {
  assert.equal(normalizeMetodo(undefined), 'simulado');
  assert.equal(normalizeMetodo('tarjeta'), 'tarjeta');
  assert.throws(() => normalizeMetodo('bitcoin'));
});

test('perfil: nombre obligatorio, opcionales vacíos se omiten', () => {
  assert.deepEqual(profileFromBody({ nombre: ' Ash ', apellidos: '', nombreEntrenador: 'ashk' }), { nombre: 'Ash', nombreEntrenador: 'ashk' });
  assert.throws(() => profileFromBody({ apellidos: 'Ketchum' }));
  assert.throws(() => profileFromBody({ nombre: 'Ash', authUid: 'otro' }));
  const doc = { authUid: 'u', email: 'a@b.c', activo: true, ...profileFromBody({ nombre: 'Ash', apellidos: 'Ketchum' }) };
  assert.equal(validateModel('usuarios', doc), doc);
});
