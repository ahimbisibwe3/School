// Part of routes_students.js: one group of student routes, tried in order.
// Returns undefined when no route of the group matches the path.
import { sendPush } from './fcm.js';
import { askQuestion, questionPhoto } from './questions.js';
import { studentTools } from './route_tools.js';
import {
  mySuggestions, sendSuggestion, complainantAct,
  staffReply, setStatus, suggestionRecipients,
} from './suggestions.js';

export function askRoute(request, env, pathname, only) {
  const sugTools = { ...studentTools, sendPush };
  if (pathname === '/suggestions/recipients') {
    only('GET');
    return suggestionRecipients(request, env, sugTools);
  }
  if (pathname === '/suggestions') {
    if (request.method === 'GET') return mySuggestions(request, env, sugTools);
    only('POST');
    return sendSuggestion(request, env, sugTools);
  }
  const suggestionAct = pathname.match(
    /^\/suggestions\/([A-Za-z0-9_-]{1,128})\/(reply|withdraw|seen|staff-reply|status)$/);
  if (suggestionAct) {
    only('POST');
    const [, id, act] = suggestionAct;
    if (act === 'staff-reply') return staffReply(request, env, sugTools, id);
    if (act === 'status') return setStatus(request, env, sugTools, id);
    return complainantAct(request, env, sugTools, id, act);
  }
  const questionTools = { ...studentTools, sendPush };
  if (pathname === '/questions') {
    only('POST');
    return askQuestion(request, env, questionTools);
  }
  const photoOfQuestion = pathname.match(/^\/questions\/([^/]+)\/photo$/);
  if (photoOfQuestion) {
    only('GET');
    return questionPhoto(request, env, questionTools, photoOfQuestion[1]);
  }
}
