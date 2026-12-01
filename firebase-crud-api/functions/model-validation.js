const models = require('./models.json');
const { invalid } = require('./validation');
function check(schema, value, path) {
  const fail = msg => { throw invalid(`${path}: ${msg}`); };
  if (value === null && schema.nullable) return;
  if (schema.enum && !schema.enum.includes(value)) fail('valor no permitido');
  switch (schema.type) {
    case 'object':
      if (!value || typeof value !== 'object' || Array.isArray(value)) fail('se requiere un objeto');
      for (const key of schema.required || []) if (!Object.hasOwn(value,key)) fail(`falta ${key}`);
      for (const [key, child] of Object.entries(value)) {
        if (!Object.hasOwn(schema.properties,key)) fail(`campo desconocido: ${key}`);
        check(schema.properties[key], child, `${path}.${key}`);
      }
      break;
    case 'string':
      if (typeof value !== 'string' || !value.trim() || value.length < (schema.minLength || 0) || value.length > (schema.maxLength || Infinity)) fail('texto inválido');
      break;
    case 'integer':
      if (!Number.isSafeInteger(value) || value < schema.minimum || value > schema.maximum) fail('entero fuera de rango');
      break;
    case 'boolean': if (typeof value !== 'boolean') fail('se requiere booleano'); break;
    case 'array':
      if (!Array.isArray(value) || value.length < schema.minItems || value.length > schema.maxItems) fail('lista inválida');
      value.forEach((item,i)=>check(schema.items,item,`${path}[${i}]`)); break;
    default: throw new Error('Esquema no soportado');
  }
}
function validateModel(collection, data) {
  check(models[collection],data,collection);
  if (collection === 'pedidos') {
    const total = data.items.reduce((sum,item)=>sum+item.cantidad*item.precioUnitarioCentavos, data.envioCentavos);
    if (total !== data.totalCentavos) throw invalid('El total debe coincidir con el importe de los productos más el envío.');
  }
  return data;
}
module.exports = { validateModel };
