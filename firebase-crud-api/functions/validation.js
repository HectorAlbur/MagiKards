class ApiError extends Error {
  constructor(status, code, message) {
    super(message); this.status = status; this.code = code;
  }
}
const invalid = message => new ApiError(400, 'VALIDATION_ERROR', message);
function documentId(value) {
  if (typeof value !== 'string' || !value || value === '.' || value === '..' ||
      value.includes('/') || /^__.*__$/.test(value) || Buffer.byteLength(value) > 1500) {
    throw invalid('Identificador de documento inválido.');
  }
  return value;
}
function pagination(query) {
  const raw = query.limit === undefined ? '20' : query.limit;
  if (typeof raw !== 'string' || !/^\d{1,3}$/.test(raw) || +raw < 1 || +raw > 100) {
    throw invalid('limit debe ser un entero entre 1 y 100.');
  }
  return { limit: +raw, cursor: query.cursor === undefined ? null : documentId(query.cursor) };
}
function payload(body) {
  const plain = v => v !== null && typeof v === 'object' && !Array.isArray(v) && Object.getPrototypeOf(v) === Object.prototype;
  if (!plain(body) || !Object.keys(body).length) throw invalid('Envía un objeto JSON no vacío.');
  function visit(value, depth, insideArray = false) {
    if (depth > 15) throw invalid('El JSON tiene demasiados niveles de anidación.');
    if (value === null || typeof value === 'boolean' || typeof value === 'string') return;
    if (typeof value === 'number' && Number.isFinite(value)) return;
    if (Array.isArray(value)) {
      if (insideArray) throw invalid('Firestore no permite arreglos directamente dentro de arreglos.');
      value.forEach(v => visit(v, depth + 1, true)); return;
    }
    if (plain(value)) {
      for (const [key, child] of Object.entries(value)) {
        if (!key || ['__proto__','constructor','prototype'].includes(key) || /^__.*__$/.test(key) || Buffer.byteLength(key) > 1500) {
          throw invalid('Nombre de campo inválido.');
        }
        visit(child, depth + 1, false);
      }
      return;
    }
    throw invalid('Tipo de dato no admitido.');
  }
  visit(body, 0);
  return body;
}
module.exports = { ApiError, invalid, documentId, pagination, payload };
