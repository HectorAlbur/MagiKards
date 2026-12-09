// Carga el catálogo de ejemplo (catalogo.json) en la API desplegada.
// Uso:  node cargar-catalogo.js https://us-central1-magikards-3a20b.cloudfunctions.net/api ID_TOKEN_DE_ADMIN
// El ID token debe ser de una cuenta cuyo UID esté en API_ALLOWED_UIDS (lo puedes copiar de Postman).
// Ejecútalo una sola vez: cada ejecución vuelve a crear los documentos.
const catalogo = require('./catalogo.json');

const [baseUrl, idToken] = process.argv.slice(2);
if (!baseUrl || !idToken) {
  console.error('Uso: node cargar-catalogo.js BASE_URL ID_TOKEN');
  process.exit(1);
}

async function post(ruta, body) {
  const res = await fetch(`${baseUrl.replace(/\/$/, '')}/${ruta}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${idToken}` },
    body: JSON.stringify(body),
  });
  const json = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`${ruta} → ${res.status} ${JSON.stringify(json.error || json)}`);
  return json.data;
}

(async () => {
  const ids = {};
  for (const { clave, ...expansion } of catalogo.expansiones) {
    const doc = await post('expansiones', expansion);
    ids[clave] = doc.id;
    console.log(`Expansión ${expansion.nombre}: ${doc.id}`);
  }
  for (const { expansion, ...producto } of catalogo.productos) {
    const doc = await post('productos', { ...producto, expansionId: expansion ? ids[expansion] : null });
    console.log(`Producto ${producto.nombre}: ${doc.id}`);
  }
  console.log('Catálogo cargado.');
})().catch(error => {
  console.error(error.message);
  process.exitCode = 1;
});
