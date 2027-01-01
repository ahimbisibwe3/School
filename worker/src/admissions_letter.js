// The admission letter's stages: the Registrar's office drafts it from the
// class the Bursar set up, submits it for review, and the Bursar confirms it
// unless the class has auto-confirm on. Only then is it sent (markAdmitted).
// Tuition and requirements always come from the class setup, never from the
// Registrar: the draft follows the Bursar's latest values, and they are frozen
// into the letter when it is sent.

export { classKeyFor, classSetup, setupKey } from './admissions_letter_setup.js';
export { saveLetter, submitLetter } from './admissions_letter_save.js';
export { confirmLetter, clearedOffer, letterReady } from './admissions_letter_confirm.js';
export { lettersToConfirm } from './admissions_letter_list.js';
