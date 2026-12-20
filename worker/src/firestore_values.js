// Firestore value format to and from plain JavaScript.


function plain(value) {
  if ('integerValue' in value) return Number(value.integerValue);
  if ('doubleValue' in value) return value.doubleValue;
  if ('booleanValue' in value) return value.booleanValue;
  if ('timestampValue' in value) return value.timestampValue;
  if ('bytesValue' in value) {
    return Uint8Array.from(atob(value.bytesValue), (c) => c.charCodeAt(0));
  }
  if ('mapValue' in value) return fields(value.mapValue);
  if ('arrayValue' in value) return (value.arrayValue.values || []).map(plain);
  return value.stringValue ?? value.timestampValue ?? null;
}
export const fields = (doc) =>
  Object.fromEntries(Object.entries(doc.fields || {}).map(([k, v]) => [k, plain(v)]));

const firestoreValue = (value) => {
  if (value === null) return { nullValue: null };
  if (value instanceof Date) return { timestampValue: value.toISOString() };
  if (value instanceof Uint8Array) {
    return { bytesValue: btoa(String.fromCharCode(...value)) };
  }
  if (typeof value === 'string') return { stringValue: value };
  if (typeof value === 'boolean') return { booleanValue: value };
  if (Number.isInteger(value)) return { integerValue: String(value) };
  if (typeof value === 'number') return { doubleValue: value };
  if (Array.isArray(value)) {
    return { arrayValue: { values: value.map(firestoreValue) } };
  }
  if (typeof value === 'object') {
    return { mapValue: { fields: encodeFields(value) } };
  }
  throw new TypeError('Unsupported Firestore value.');
};

export const encodeFields = (data) =>
  Object.fromEntries(
    Object.entries(data).map(([key, value]) => [key, firestoreValue(value)]),
  );
