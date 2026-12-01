const { onRequest } = require('firebase-functions/v2/https');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getAuth } = require('firebase-admin/auth');
const { createApp } = require('./app');
initializeApp();
exports.api = onRequest({ region: 'us-central1', maxInstances: 2, minInstances: 0, timeoutSeconds: 30, memory: '256MiB', invoker: 'public' }, createApp({ db: getFirestore(), auth: getAuth() }));
