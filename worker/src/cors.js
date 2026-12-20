// CORS headers for the website.


// Browsers only: lets the listed website origins call this Worker.
export function withCors(request, env, response) {
  const origin = request.headers.get('Origin');
  const allowed = (env.ALLOWED_ORIGINS || '').split(',').map((o) => o.trim());
  if (!origin || !allowed.includes(origin)) return response;
  const out = new Response(response.body, response);
  out.headers.set('Access-Control-Allow-Origin', origin);
  out.headers.set('Access-Control-Allow-Methods', 'GET, PUT, POST, DELETE, OPTIONS');
  out.headers.set('Access-Control-Allow-Headers', 'Authorization, Content-Type, X-Device-Id, X-Application-Token');
  out.headers.set('Access-Control-Max-Age', '86400');
  out.headers.append('Vary', 'Origin');
  return out;
}
