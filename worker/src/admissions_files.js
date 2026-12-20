// An applicant's passport photo and academic documents, under
// admissions/{applicationId}/ in the private bucket. What is stored there is
// the record of what was attached: there is no second list to drift from it.

export const MB = 1024 * 1024;

export const PHOTO_MAX = 5 * MB;

export const DOCUMENT_MAX = 3 * MB;

export const PROOF_MAX = 3 * MB;

export const DOCUMENTS_TOTAL_MAX = 6 * MB;

export const DOCUMENTS_MAX = 6;

export const TYPES = {
  jpg: 'image/jpeg', jpeg: 'image/jpeg', png: 'image/png',
  heic: 'image/heic', pdf: 'application/pdf',
};

// The first bytes must agree with the extension, so a file cannot pose as
// another kind.
export function looksLike(ext, b) {
  const at = (offset, ...values) => values.every((v, i) => b[offset + i] === v);
  if (ext === 'jpg' || ext === 'jpeg') return at(0, 0xff, 0xd8, 0xff);
  if (ext === 'png') return at(0, 0x89, 0x50, 0x4e, 0x47);
  if (ext === 'pdf') return at(0, 0x25, 0x50, 0x44, 0x46);
  return at(4, 0x66, 0x74, 0x79, 0x70); // heic: "ftyp"
}

export const prefix = (id) => `admissions/${id}/`;

export async function listFiles(env, id) {
  const { objects } = await env.BUCKET.list({
    prefix: prefix(id), include: ['customMetadata'],
  });
  return objects.map((o) => ({
    file: o.key.slice(prefix(id).length),
    name: o.customMetadata?.name ?? '',
    size: o.size,
  }));
}

export const isPhoto = (f) => f.file === 'photo';

// The screenshot of the payment message; one file, kept apart from the documents.
export const isProof = (f) => f.file === 'payment';

export const isDocument = (f) => !isPhoto(f) && !isProof(f);

/** True once a payment screenshot is attached. */
export async function hasProof(env, id) {
  return (await listFiles(env, id)).some(isProof);
}

/**
 * Why these files cannot be submitted, or null. A payment by mobile money
 * ([needsProof]) must come with a screenshot of the payment message.
 */
export function filesProblem(files, { needsProof = false } = {}) {
  const documents = files.filter(isDocument);
  if (!files.some(isPhoto)) return 'Attach your passport photo.';
  if (needsProof && !files.some(isProof)) {
    return 'Attach a screenshot of your payment message.';
  }
  if (documents.length === 0) return 'Attach your academic documents.';
  if (documents.length > DOCUMENTS_MAX) return `Attach at most ${DOCUMENTS_MAX} documents.`;
  if (documents.reduce((sum, f) => sum + f.size, 0) > DOCUMENTS_TOTAL_MAX) {
    return 'Your documents are more than 6 MB together.';
  }
  return null;
}

export { removeAllFiles, removeFile, sendFile, storeFile } from './admissions_file_store.js';
