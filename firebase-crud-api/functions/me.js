// Rutas para la app iOS. Trabajan siempre con el usuario dueño del ID token:
// ningún cliente puede leer ni modificar el perfil, carrito o pedidos de otro.
const collections = require('./collections');
const { ApiError, invalid } = require('./validation');
const { validateModel } = require('./model-validation');
const { normalizeCartItems, normalizeMetodo, buildOrder, buildPayment } = require('./checkout');

const PROFILE_FIELDS = ['nombre', 'apellidos', 'nombreEntrenador'];

// Deja solo los campos de texto permitidos y quita los opcionales vacíos.
function profileFromBody(body) {
  for (const key of Object.keys(body)) {
    if (!PROFILE_FIELDS.includes(key)) throw invalid(`campo desconocido: ${key}`);
  }
  const profile = {};
  for (const key of PROFILE_FIELDS) {
    const value = body[key];
    if (value === undefined || value === null) continue;
    if (typeof value !== 'string') throw invalid(`${key} debe ser texto.`);
    if (value.trim()) profile[key] = value.trim();
  }
  if (!profile.nombre) throw invalid('El nombre es obligatorio.');
  return profile;
}

function registerMeRoutes(app, { db, authenticate, readBody, wrap, ok, record }) {
  const usuarios = db.collection(collections.usuarios);
  const carritos = db.collection(collections.carritos);
  const productos = db.collection(collections.productos);
  const pedidos = db.collection(collections.pedidos);
  const pagos = db.collection(collections.pagos);

  // El documento del usuario y el de su carrito usan el UID como ID.
  const emptyCart = uid => ({ usuarioId: uid, items: [], estado: 'activo' });

  // ---------- Perfil ----------
  app.get('/me', authenticate, wrap(async (req, res) => {
    const snap = await usuarios.doc(req.uid).get();
    if (!snap.exists) throw new ApiError(404, 'PROFILE_NOT_FOUND', 'Todavía no completas tu perfil.');
    ok(res, record(snap));
  }));

  app.put('/me', authenticate, ...readBody, wrap(async (req, res) => {
    const fields = {
      authUid: req.uid,
      email: req.email || 'sin-correo',
      activo: true,
      ...profileFromBody(req.validBody),
    };
    validateModel('usuarios', fields);
    await usuarios.doc(req.uid).set(fields);
    ok(res, { id: req.uid, fields });
  }));

  // ---------- Carrito ----------
  app.get('/me/carrito', authenticate, wrap(async (req, res) => {
    const snap = await carritos.doc(req.uid).get();
    ok(res, snap.exists ? record(snap) : { id: req.uid, fields: emptyCart(req.uid) });
  }));

  app.put('/me/carrito', authenticate, ...readBody, wrap(async (req, res) => {
    const fields = { ...emptyCart(req.uid), items: normalizeCartItems(req.validBody.items) };
    validateModel('carritos', fields);
    await carritos.doc(req.uid).set(fields);
    ok(res, { id: req.uid, fields });
  }));

  // ---------- Pedidos ----------
  app.get('/me/pedidos', authenticate, wrap(async (req, res) => {
    const { docs } = await pedidos.where('usuarioId', '==', req.uid).get();
    const items = docs.map(record).sort((a, b) => String(b.fields.fecha).localeCompare(String(a.fields.fecha)));
    ok(res, { items, nextCursor: null });
  }));

  // Convierte el carrito en un pedido confirmado, descuenta stock,
  // registra un pago simulado y vacía el carrito. Todo o nada (transacción).
  app.post('/me/checkout', authenticate, ...readBody, wrap(async (req, res) => {
    const metodo = normalizeMetodo(req.validBody.metodo);
    const cartRef = carritos.doc(req.uid);
    const pedidoRef = pedidos.doc();
    const pagoRef = pagos.doc();

    const result = await db.runTransaction(async tx => {
      // En una transacción de Firestore todas las lecturas van antes que las escrituras.
      const cartSnap = await tx.get(cartRef);
      const cartItems = cartSnap.exists ? normalizeCartItems(cartSnap.data().items || []) : [];
      if (!cartItems.length) throw new ApiError(400, 'EMPTY_CART', 'Tu carrito está vacío.');

      const productRefs = cartItems.map(item => productos.doc(item.productoId));
      const productSnaps = await tx.getAll(...productRefs);
      const productsById = Object.fromEntries(productSnaps.map(snap => [snap.id, snap.exists ? snap.data() : undefined]));

      const { pedido, stockUpdates } = buildOrder({
        usuarioId: req.uid,
        cartItems,
        productsById,
        fecha: new Date().toISOString(),
      });
      validateModel('pedidos', pedido);
      const pago = buildPayment({ pedidoId: pedidoRef.id, totalCentavos: pedido.totalCentavos, metodo });
      validateModel('pagos', pago);

      stockUpdates.forEach(({ productoId, stock }) => tx.update(productos.doc(productoId), { stock }));
      tx.set(pedidoRef, pedido);
      tx.set(pagoRef, pago);
      tx.set(cartRef, emptyCart(req.uid));
      return { pedido, pago };
    });

    ok(res, {
      pedido: { id: pedidoRef.id, fields: result.pedido },
      pago: { id: pagoRef.id, fields: result.pago },
    }, 201);
  }));
}

module.exports = { registerMeRoutes, profileFromBody };
