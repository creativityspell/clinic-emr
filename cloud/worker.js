// Clinic EMR Cloudflare Worker — free cloud backup (R2) + SMS/WhatsApp relay.
//
// What it does:
//   PUT  /backup  → stores the encrypted blob in R2
//   GET  /backup  → returns it (for restore/sync)
//   POST /sms     → sends via Twilio (WhatsApp first, SMS fallback)
//
// CORS is allowlisted for the private Pages app, public GitHub Pages demo,
// and localhost. Native Windows/Android clients send no Origin and are allowed.
//
// Bindings / secrets (Cloudflare dashboard → Worker → Settings → Variables):
//   SECRET          shared secret (the app sends it as x-secret)
//   BUCKET          R2 bucket binding (Settings → Bindings → R2 bucket, name BUCKET)
//   TWILIO_SID      Twilio Account SID
//   TWILIO_TOKEN    Twilio Auth Token
//   TWILIO_SMS_FROM e.g. +12025550123
//   TWILIO_WA_FROM  e.g. whatsapp:+14155238886  (optional; enables WhatsApp-first)

const ALLOWED_EXACT = new Set([
  'https://clinic-emr-private.pages.dev',
  'https://creativityspell.github.io',
]);

function isAllowedOrigin(origin) {
  if (!origin) return true; // native apps
  if (ALLOWED_EXACT.has(origin)) return true;
  if (/^https:\/\/[a-z0-9]+\.clinic-emr-private\.pages\.dev$/.test(origin)) return true;
  if (/^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin)) return true;
  return false;
}

function corsFor(request) {
  const origin = request.headers.get('Origin') || '';
  const allowOrigin = !origin
    ? '*'
    : (isAllowedOrigin(origin) ? origin : 'https://clinic-emr-private.pages.dev');
  return {
    'access-control-allow-origin': allowOrigin,
    'access-control-allow-methods': 'GET, PUT, POST, OPTIONS',
    'access-control-allow-headers': 'content-type, x-secret',
    'access-control-max-age': '86400',
    'vary': 'Origin',
  };
}

export default {
  async fetch(request, env) {
    const CORS = corsFor(request);
    if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });

    const url = new URL(request.url);
    const secret = request.headers.get('x-secret') || '';
    if (env.SECRET && secret !== env.SECRET) return json({ error: 'unauthorized' }, 401, CORS);

    if (url.pathname === '/backup' && request.method === 'PUT') {
      if (!env.BUCKET) return json({ error: 'no BUCKET bound' }, 500, CORS);
      const body = await request.text();
      // Guard against an empty/partial write wiping the only cloud copy.
      if (!body || body.length < 2) return json({ error: 'empty body' }, 400, CORS);
      await env.BUCKET.put('clinic_state.enc', body);
      return json({ ok: true }, 200, CORS);
    }

    if (url.pathname === '/backup' && request.method === 'GET') {
      if (!env.BUCKET) return json({ error: 'no BUCKET bound' }, 500, CORS);
      const obj = await env.BUCKET.get('clinic_state.enc');
      if (!obj) return json({ error: 'not found' }, 404, CORS);
      return new Response(await obj.text(), {
        headers: { 'content-type': 'text/plain', 'cache-control': 'no-store', ...CORS },
      });
    }

    if (url.pathname === '/sms' && request.method === 'POST') {
      const { to, text } = await request.json();
      const number = normalise(to);
      if (!number) return json({ error: 'bad number' }, 400, CORS);
      if (!env.TWILIO_SID || !env.TWILIO_TOKEN) return json({ error: 'no provider configured' }, 500, CORS);

      // WhatsApp first (if a sender is configured), then fall back to plain SMS.
      if (env.TWILIO_WA_FROM) {
        const r = await twilio(env, env.TWILIO_WA_FROM, `whatsapp:${number}`, text);
        if (r.ok) return json({ ok: true, via: 'whatsapp' }, 200, CORS);
      }
      if (env.TWILIO_SMS_FROM) {
        const r = await twilio(env, env.TWILIO_SMS_FROM, number, text);
        return json({ ok: r.ok, via: 'sms', status: r.status }, 200, CORS);
      }
      return json({ error: 'no sender number configured' }, 500, CORS);
    }

    return json({ ok: true, note: 'clinic-sync worker' }, 200, CORS);
  },
};

function normalise(raw) {
  let d = String(raw || '').replace(/\D/g, '');
  if (!d) return '';
  if (d.startsWith('0')) d = '92' + d.slice(1);
  if (d.length === 10) d = '92' + d;
  return '+' + d;
}

async function twilio(env, from, to, body) {
  const auth = btoa(`${env.TWILIO_SID}:${env.TWILIO_TOKEN}`);
  const res = await fetch(`https://api.twilio.com/2010-04-01/Accounts/${env.TWILIO_SID}/Messages.json`, {
    method: 'POST',
    headers: { authorization: `Basic ${auth}`, 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ From: from, To: to, Body: body }),
  });
  return { ok: res.ok, status: res.status };
}

function json(o, status = 200, cors = {}) {
  return new Response(JSON.stringify(o), { status, headers: { 'content-type': 'application/json', ...cors } });
}
