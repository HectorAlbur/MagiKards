// Lógica pura del checkout de la app: no toca Firestore, así se puede probar sin emulador.
const { ApiError, invalid } = require('./validation');

// Costo fijo de envío en centavos MXN ($50.00).
const ENVIO_CENTAVOS = 5000;
const METODOS_PAGO = ['tarjeta', 'transferencia', 'efectivo', 'simulado'];

// Valida y normaliza los productos del carrito que manda la app.
// Une renglones repetidos del mismo producto sumando cantidades.
function normalizeCartItems(items) {
  if (!Array.isArray(items)) throw invalid('items debe ser una lista.');
  const merged = new Map();
  for (const item of items) {
    if (!item || typeof item !== 'object' || Array.isArray(item)) throw invalid('Cada producto del carrito debe ser un objeto.');
    const { productoId, cantidad } = item;
    if (typeof productoId !== 'string' || !productoId.trim() || productoId.includes('/')) throw invalid('productoId inválido.');
    if (!Number.isSafeInteger(cantidad) || cantidad < 1 || cantidad > 99) throw invalid('cantidad debe ser un entero entre 1 y 99.');
    merged.set(productoId, (merged.get(productoId) || 0) + cantidad);
  }
  if (merged.size > 50) throw invalid('El carrito admite máximo 50 productos distintos.');
  return [...merged].map(([productoId, cantidad]) => ({ productoId, cantidad }));
}

function normalizeMetodo(metodo) {
  if (metodo === undefined) return 'simulado';
  if (!METODOS_PAGO.includes(metodo)) throw invalid('Método de pago no permitido.');
  return metodo;
}

// Arma el pedido a partir del carrito y del catálogo actual.
// productsById: { [id]: campos del producto o undefined si no existe }.
function buildOrder({ usuarioId, cartItems, productsById, fecha }) {
  if (!cartItems.length) throw new ApiError(400, 'EMPTY_CART', 'Tu carrito está vacío.');
  const items = cartItems.map(({ productoId, cantidad }) => {
    const product = productsById[productoId];
    if (!product || product.activo !== true) {
      throw new ApiError(409, 'PRODUCT_UNAVAILABLE', `Un producto de tu carrito ya no está disponible.`);
    }
    if (product.stock < cantidad) {
      throw new ApiError(409, 'INSUFFICIENT_STOCK',
        product.stock === 0
          ? `${product.nombre} está agotado.`
          : `Solo quedan ${product.stock} pieza(s) de ${product.nombre}.`);
    }
    return { productoId, nombre: product.nombre, cantidad, precioUnitarioCentavos: product.precioCentavos };
  });
  const subtotal = items.reduce((sum, item) => sum + item.cantidad * item.precioUnitarioCentavos, 0);
  const pedido = {
    usuarioId,
    items,
    envioCentavos: ENVIO_CENTAVOS,
    totalCentavos: subtotal + ENVIO_CENTAVOS,
    moneda: 'MXN',
    estado: 'confirmado',
    fecha,
  };
  // Stock que debe quedar en cada producto después de la compra.
  const stockUpdates = items.map(({ productoId, cantidad }) => ({
    productoId,
    stock: productsById[productoId].stock - cantidad,
  }));
  return { pedido, stockUpdates };
}

function buildPayment({ pedidoId, totalCentavos, metodo }) {
  return {
    pedidoId,
    importeCentavos: totalCentavos,
    moneda: 'MXN',
    metodo,
    // El pago es de prueba: siempre se aprueba, no hay pasarela.
    estado: 'aprobado',
    referencia: `SIM-${pedidoId.slice(0, 8).toUpperCase()}`,
  };
}

module.exports = { ENVIO_CENTAVOS, normalizeCartItems, normalizeMetodo, buildOrder, buildPayment };
