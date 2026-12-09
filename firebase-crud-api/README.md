# MagiKards — API REST para Pokémon TCG

API HTTP única (`api`) con Cloud Functions de segunda generación, Node.js 22, Express y Firebase Admin SDK. Incluye 30 operaciones CRUD (cinco por colección), Swagger UI, especificación OpenAPI 3.0.3 y colección Postman con pruebas de ciclo completo.

**Alcance:** API académica de una tienda propia. Seis colecciones: `expansiones`, `productos`, `usuarios`, `carritos`, `pedidos`, `pagos`. Los esquemas y los ejemplos están en `functions/models.json` y `functions/fixtures.json`. Firebase Authentication administra credenciales; `usuarios` solo conserva el perfil y `authUid`. No guardar tarjetas, CVV ni contraseñas. Los precios son enteros en centavos MXN; 15000 equivale a $150.00. PATCH reemplaza campos de primer nivel y valida el documento completo; los arreglos se reemplazan completos. DELETE no borra dependencias. No usar con datos reales.

### Permisos

| Quién | Qué puede hacer |
| --- | --- |
| Cualquier usuario con sesión (ID token válido) | Leer `expansiones` y `productos` (`GET`) y usar las rutas `/me` |
| Administradores (UID en `API_ALLOWED_UIDS`) | Todo lo anterior y el CRUD completo de las seis colecciones |

### Rutas de la app iOS (`/me`)

Siempre trabajan con el usuario dueño del token; nadie puede ver ni cambiar datos de otro usuario. El perfil y el carrito usan el UID como ID del documento.

| Método | Ruta | Qué hace |
| --- | --- | --- |
| GET | /me | Perfil del usuario (404 `PROFILE_NOT_FOUND` si aún no lo guarda) |
| PUT | /me | Guarda `nombre` (obligatorio), `apellidos` y `nombreEntrenador`; `authUid`, `email` y `activo` los pone el servidor |
| GET | /me/carrito | Carrito del usuario (vacío si no existe) |
| PUT | /me/carrito | Reemplaza `items: [{ productoId, cantidad }]` (1 a 99 por producto) |
| GET | /me/pedidos | Pedidos del usuario, del más reciente al más antiguo |
| POST | /me/checkout | Body `{ "metodo": "simulado" }`. En una transacción: valida stock, descuenta inventario, crea el pedido `confirmado` (envío fijo de $50.00), registra un pago simulado `aprobado` y vacía el carrito. Errores: 400 `EMPTY_CART`, 409 `INSUFFICIENT_STOCK` o `PRODUCT_UNAVAILABLE` |

El pago es un documento de prueba, no un cobro: no hay pasarela.

## 1. Requisitos

- Node.js 22 y npm. Verificar `node -v` y `npm -v`.
- Firebase CLI: `npm install -g firebase-tools` (si ya está instalada, verificar `firebase --version`).
- JDK 21 o superior para el emulador de Firestore (verificar `java -version`).
- Postman. Para nube, acceso al proyecto de Firebase con permisos de despliegue y facturación.

Desde la carpeta descomprimida:

```sh
cd functions
npm install
npm test
cd ..
```

## 2. Probar localmente primero (sin Blaze)

El prefijo `demo-` evita conectar con un proyecto real. Ejecutar desde la raíz:

```sh
firebase emulators:start --project demo-crud-ios --only auth,firestore,functions --export-on-exit=./emulator-data
```

1. Abrir http://127.0.0.1:4000/auth y crear un usuario de prueba con correo y contraseña. Copiar su UID.
2. Crear `functions/.env.local` con `API_ALLOWED_UIDS=UID_COPIADO`. Para varias cuentas separar los UID por comas. No usar espacios ni comillas innecesarias.
3. Para que se lea la configuración sin perder el usuario del emulador, detenerlo con Ctrl+C, exportando datos. La primera ejecución puede iniciarse con `--export-on-exit=./emulator-data` para exportar al cerrar. Si no se inició así, ejecutar en otra terminal `firebase emulators:export ./emulator-data --project demo-crud-ios` **antes de detenerlo**. Reiniciar con:

```sh
firebase emulators:start --project demo-crud-ios --only auth,firestore,functions --import=./emulator-data --export-on-exit=./emulator-data
```

Si no se pudo exportar, recrear la cuenta en la UI con el mismo UID si es posible; en caso contrario volver a configurar el nuevo UID y exportar/reiniciar.

4. Abrir `http://127.0.0.1:5001/demo-crud-ios/us-central1/api/health` para confirmar que la función responde. Swagger: `http://127.0.0.1:5001/demo-crud-ios/us-central1/api/docs`.
5. Importar `postman/Firestore_CRUD.postman_collection.json` en Postman. Seleccionar la colección, Variables; ingresar `email` y `password` de la cuenta del emulador (no compartir). Mantener las demás URL locales y `apiKey=fake-api-key`.
6. Enviar `Iniciar sesión Firebase` dentro de `00 - Autenticación y estado`; su script guarda el ID token. Probar las carpetas de cada colección en orden o usar Collection Runner para ejecutar todo. Se crean y eliminan documentos de prueba por su propio ID. Los identificadores de relación de los ejemplos corresponden a los fixtures locales; no se comprueba su existencia. Comprobar en `http://127.0.0.1:4000/firestore`.
7. Para Swagger, copiar el `idToken` del inicio de sesión a **Authorize** (sin prefijo Bearer). Seleccionar una operación, Try it out, Execute.

## 3. Adaptar al proyecto real de Firebase

1. Abrir Firebase Console → proyecto → Firestore Database. Confirmar el ID del proyecto. Las colecciones se crean al agregar el primer documento; no hace falta crearlas vacías. El código usa la base `(default)` y colecciones raíz.
2. Si cambian los nombres o campos, actualizar `functions/collections.js`, `models.json`, OpenAPI, fixtures y Postman según corresponda. Si hay código Firebase existente, integrar `functions/` y sus dependencias sin sobrescribir funciones/configuraciones existentes. Cambiar el nombre de exportación si `api` ya existe. No desplegar las reglas del ejemplo a un proyecto existente; bloquearían el acceso directo que pudiera necesitar la app iOS.
3. En Firebase Authentication → Sign-in method, habilitar correo/contraseña si aún no está configurado y si está autorizado por el equipo. En Users, crear/seleccionar una cuenta de pruebas y copiar UID. No usar usuarios reales para pruebas de borrado.
4. Crear `functions/.env.ID_DEL_PROYECTO` con `API_ALLOWED_UIDS=UID_REAL` (sustituir ID y UID reales). La lista vacía deniega todos los CRUD. Mantener fuera de Git. Las credenciales de servicio se obtienen automáticamente en Cloud Functions; no descargar claves privadas ni incluirlas en el código.
5. Confirmar que la base Firestore existe y elegir una región de función cercana a la base si procede; `us-central1` es un ejemplo. Si se cambia región, actualizar URLs.

## 3.1 Pasos concretos para MagiKards (`magikards-3a20b`)

1. Firebase Console → **Firestore Database** → crear la base `(default)` si no existe (modo producción; la app no accede directo a Firestore, todo pasa por la API).
2. Firebase Console → **Authentication** → Users: copiar el UID de la(s) cuenta(s) que serán administradoras.
3. Crear `firebase-crud-api/functions/.env.magikards-3a20b` (no se sube a Git) con:

```sh
API_ALLOWED_UIDS=UID_ADMIN_1,UID_ADMIN_2
```

4. Desplegar (sección 4) con `--project magikards-3a20b`. La URL debe quedar como `https://us-central1-magikards-3a20b.cloudfunctions.net/api`, que es la que usa la app en `Network/ApiConfig.swift`. Si el CLI imprime otra URL, actualizar ese archivo.
5. Cargar el catálogo de ejemplo con una cuenta administradora (el ID token se obtiene con la petición `Iniciar sesión Firebase` de Postman):

```sh
cd catalogo
node cargar-catalogo.js https://us-central1-magikards-3a20b.cloudfunctions.net/api ID_TOKEN_DE_ADMIN
```

También se pueden agregar productos uno por uno desde Swagger (`/docs`).

## 4. Desplegar (requiere plan Blaze)

Solo una persona del equipo necesita vincular facturación, con autorización del propietario. Configurar alertas de presupuesto y, si está disponible, límite de gasto del servicio Cloud Functions/Cloud Run. Alertas no son límites. La función fija máximo 2 instancias y mínimo 0; no garantizan costo cero. Revisar también cargos de Firestore, compilación y Artifact Registry.

```sh
firebase login
firebase projects:list
firebase deploy --only functions:api --project ID_DEL_PROYECTO
```

Usar la URL exacta que imprime el CLI. Si pregunta por limpieza de imágenes de Artifact Registry, definir una política de retención corta de acuerdo con el equipo. No ejecutar `firebase deploy` sin `--only` ni desplegar reglas de ejemplo en el proyecto existente. Si una política de la organización impide un invocador HTTP público, pedir al administrador una configuración permitida. El endpoint HTTP es invocable públicamente a nivel IAM, pero los datos requieren token y UID autorizado dentro de la app.

## 5. Postman en nube y entrega

Actualizar las variables de colección:

- `baseUrl`: URL exacta de la función (sin `/` final).
- `authUrl`: `https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword`.
- `apiKey`: Web API Key del proyecto (Firebase Console → Configuración del proyecto → General). No es una clave privada de servicio.
- `email` y `password`: cuenta de prueba autorizada (variables locales/secretas, no exportar valores).

Enviar inicio de sesión y ejecutar las pruebas. Si se usa otro proveedor de Auth, obtener un ID token con el SDK correspondiente y colocarlo manualmente en `idToken`. El token expira; iniciar sesión de nuevo si es necesario. El código no registra el token. No compartir la contraseña ni exportar un ID token.

Abrir `BASE_URL/docs` y `BASE_URL/openapi.json`. Para entregar, incluir URL Swagger, JSON OpenAPI, colección Postman sin secretos, y evidencia de pruebas ejecutadas. El Runner debe mostrar los estados esperados, incluido 401/400/404. No se han ejecutado las pruebas de integración en el proyecto real.

## Rutas

Para cada colección `expansiones`, `productos`, `usuarios`, `carritos`, `pedidos`, `pagos`:

| Método | Ruta | HTTP exitoso |
| --- | --- | --- |
| GET | /coleccion?limit=20 | 200 |
| POST | /coleccion | 201 |
| GET | /coleccion/:id | 200 |
| PATCH | /coleccion/:id | 200 |
| DELETE | /coleccion/:id | 200 |

Consultar lista con `limit` (1–100) y `cursor` (valor de `nextCursor` devuelto). Para respuestas exitosas: `{ "success": true, "data": ..., "error": null }`. Para errores: `{ "success": false, "data": null, "error": { "code": "NOT_FOUND", "message": "Documento no encontrado." } }`. Algunos errores externos a Express (IAM, cuota de plataforma, parseo previo por infraestructura) pueden tener otro formato.

## Referencias oficiales

- https://firebase.google.com/docs/functions/get-started?hl=es-419
- https://firebase.google.com/docs/functions/local-emulator
- https://firebase.google.com/docs/auth/admin/verify-id-tokens
- https://firebase.google.com/docs/projects/billing/firebase-pricing-plans
- https://firebase.google.com/docs/projects/billing/spend-caps
- https://firebase.google.com/docs/firestore/security/get-started

## Datos iniciales (solo emulador)

Con el emulador de Firestore activo para `demo-crud-ios`, en otra terminal (macOS/Linux):

```sh
cd functions
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 node seed.js
```

PowerShell: `$env:FIRESTORE_EMULATOR_HOST="127.0.0.1:8080"; node seed.js` desde `functions/`. El script solo admite el emulador local, crea siete documentos de ejemplo y no reemplaza documentos existentes. Los datos son ficticios y los precios no son cotizaciones. El perfil demo no es una cuenta real de Authentication. Para la nube, crear Firestore si aún no existe y agregar documentos mediante POST de Swagger/Postman con IDs reales de las relaciones; no ejecutar el seed en producción. Las pruebas de CRUD eliminan sus documentos temporales: para que las colecciones permanezcan visibles hay que conservar al menos un documento en cada una.
