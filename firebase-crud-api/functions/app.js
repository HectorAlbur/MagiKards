const express = require('express');
const path = require('node:path');
const { FieldPath, Timestamp, GeoPoint, DocumentReference } = require('firebase-admin/firestore');
const { getAbsoluteFSPath } = require('swagger-ui-dist');
const collections = require('./collections');
const { ApiError, invalid, documentId, pagination, payload } = require('./validation');
const openapi = require('./openapi.json');
const { validateModel } = require('./model-validation');
const { registerMeRoutes } = require('./me');

// Colecciones que cualquier usuario con sesión puede consultar (catálogo de la tienda).
// Crear, editar y borrar sigue siendo solo para administradores (API_ALLOWED_UIDS).
const PUBLIC_READ = new Set(['expansiones', 'productos']);

const wrap = handler => (req, res, next) => Promise.resolve().then(() => handler(req, res, next)).catch(next);
const ok = (res, data, status = 200) => res.status(status).json({ success: true, data, error: null });
const fail = (res, status, code, message) => res.status(status).json({ success: false, data: null, error: { code, message } });
const missing = () => new ApiError(404, 'NOT_FOUND', 'Documento no encontrado.');

// Firestore admite tipos adicionales a JSON. Se convierten para lectura HTTP.
function toJSON(value) {
  if (value instanceof Timestamp) return value.toDate().toISOString();
  if (value instanceof GeoPoint) return { latitude: value.latitude, longitude: value.longitude };
  if (value instanceof DocumentReference) return { path: value.path };
  if (Buffer.isBuffer(value) || value instanceof Uint8Array) return { base64: Buffer.from(value).toString('base64') };
  if (Array.isArray(value)) return value.map(toJSON);
  if (value && typeof value === 'object') return Object.fromEntries(Object.entries(value).map(([k,v]) => [k,toJSON(v)]));
  return value;
}
const record = snap => ({ id: snap.id, fields: toJSON(snap.data()) });

function createApp({ db, auth }) {
  const app = express();
  app.disable('x-powered-by');
  app.set('query parser', 'simple');
  app.use((req, res, next) => { res.set('Cache-Control', 'no-store'); next(); });
  app.get('/health', (req,res) => ok(res, { status: 'ok' }));
  app.get('/openapi.json', (req,res) => res.json(openapi));
  app.use('/swagger-assets', express.static(getAbsoluteFSPath(), { index: false }));
  app.get('/docs', (req,res) => res.type('html').sendFile(path.join(__dirname,'swagger.html')));

  // Cloud Functions es accesible por HTTP; la autorización se aplica aquí.
  // No hay bypass, ni siquiera en el emulador.
  // authenticate: cualquier usuario de Firebase Auth con un ID token válido.
  const authenticate = wrap(async (req,res,next) => {
    const token = /^Bearer (\S+)$/i.exec(req.get('Authorization') || '');
    if (!token) throw new ApiError(401,'UNAUTHENTICATED','Envía un ID token de Firebase como Bearer token.');
    let decoded;
    try { decoded = await auth.verifyIdToken(token[1], true); }
    catch (error) {
      if (['auth/argument-error','auth/invalid-id-token','auth/id-token-expired','auth/id-token-revoked','auth/user-disabled','auth/user-not-found','auth/invalid-argument'].includes(error.code)) {
        throw new ApiError(401,'UNAUTHENTICATED','Token inválido, expirado o revocado.');
      }
      throw error;
    }
    const allowed = (process.env.API_ALLOWED_UIDS || '').split(',').map(s=>s.trim()).filter(Boolean);
    req.uid = decoded.uid;
    req.email = decoded.email || '';
    req.isAdmin = allowed.includes(decoded.uid);
    next();
  });
  // adminOnly: además del token, el UID debe estar en API_ALLOWED_UIDS.
  const adminOnly = (req,res,next) => req.isAdmin
    ? next()
    : next(new ApiError(403,'FORBIDDEN','La cuenta no tiene acceso a esta operación.'));
  const authorize = [authenticate, adminOnly];
  const parse = express.json({ limit: '128kb' });
  const readBody = [ (req,res,next) => {
    if (req.rawBody && req.rawBody.length > 128 * 1024) return next(new ApiError(413,'PAYLOAD_TOO_LARGE','El cuerpo supera 128 KB.'));
    if (!req.is('application/json')) return next(new ApiError(415,'UNSUPPORTED_MEDIA_TYPE','Usa Content-Type: application/json.'));
    next();
  }, parse, (req,res,next) => { try { req.validBody = payload(req.body); next(); } catch(e) { next(e); } } ];

  // Rutas de la app iOS: perfil, carrito, pedidos y checkout del usuario con sesión.
  registerMeRoutes(app, { db, authenticate, readBody, wrap, ok, record });

  for (const [route, collection] of Object.entries(collections)) {
    const root = `/${route}`;
    const col = db.collection(collection);
    const canRead = PUBLIC_READ.has(route) ? authenticate : authorize;
    app.get(root, canRead, wrap(async (req,res) => {
      const { limit, cursor } = pagination(req.query);
      let query = col.orderBy(FieldPath.documentId()).limit(limit + 1);
      if (cursor !== null) query = query.startAfter(cursor);
      const { docs } = await query.get();
      const items = docs.slice(0,limit).map(record);
      ok(res,{ items, nextCursor: docs.length > limit ? items.at(-1).id : null });
    }));
    app.post(root, authorize, ...readBody, wrap(async (req,res) => {
      validateModel(route, req.validBody);
      const ref = await col.add(req.validBody);
      ok(res,{ id: ref.id, fields: req.validBody },201);
    }));
    app.get(`${root}/:id`, canRead, wrap(async (req,res) => {
      const snap = await col.doc(documentId(req.params.id)).get();
      if (!snap.exists) throw missing();
      ok(res,record(snap));
    }));
    app.patch(`${root}/:id`, authorize, ...readBody, wrap(async (req,res) => {
      const ref = col.doc(documentId(req.params.id));
      // PATCH reemplaza campos de primer nivel y valida el documento resultante.
      await db.runTransaction(async tx => {
        const snap = await tx.get(ref);
        if (!snap.exists) throw missing();
        validateModel(route, { ...snap.data(), ...req.validBody });
        tx.update(ref, req.validBody);
      });
      ok(res,{ id: ref.id, updated: true });
    }));
    app.delete(`${root}/:id`, authorize, wrap(async (req,res) => {
      const ref = col.doc(documentId(req.params.id));
      await db.runTransaction(async tx => {
        const snap = await tx.get(ref);
        if (!snap.exists) throw missing();
        tx.delete(ref);
      });
      ok(res,{ id: ref.id, deleted: true });
    }));
    app.all([root, `${root}/:id`], authorize, (req,res) => {
      const methods = req.params.id === undefined ? 'GET, HEAD, POST' : 'GET, HEAD, PATCH, DELETE';
      res.set('Allow',methods);
      fail(res,405,'METHOD_NOT_ALLOWED','Método HTTP no permitido para este endpoint.');
    });
  }
  app.use((req,res)=>fail(res,404,'ROUTE_NOT_FOUND','Endpoint no encontrado.'));
  app.use((err,req,res,next)=>{
    if (res.headersSent) return next(err);
    if (err instanceof ApiError) return fail(res,err.status,err.code,err.message);
    if (err.type === 'entity.parse.failed' || err instanceof URIError) return fail(res,400,'VALIDATION_ERROR','JSON o URL inválidos.');
    if (err.type === 'entity.too.large') return fail(res,413,'PAYLOAD_TOO_LARGE','El cuerpo supera 128 KB.');
    if (err.code === 3 || err.code === 'invalid-argument') return fail(res,400,'VALIDATION_ERROR','Firestore rechazó los datos.');
    if (err.code === 8 || err.code === 'resource-exhausted') return fail(res,429,'RESOURCE_EXHAUSTED','Límite de recursos alcanzado.');
    if ([4,14,'deadline-exceeded','unavailable'].includes(err.code)) return fail(res,503,'SERVICE_UNAVAILABLE','Firestore no está disponible temporalmente.');
    console.error('Error de API', { name: err.name, code: err.code });
    return fail(res,500,'INTERNAL_ERROR','Error interno del servidor.');
  });
  return app;
}
module.exports = { createApp };
