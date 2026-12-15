// Clinic EMR Cloudflare Worker — free cloud backup (R2) + SMS/WhatsApp relay.
//
// What it does:
//   PUT  /backup  → stores the encrypted blob in R2
//   GET  /backup  → returns it (for restore/sync)
//   POST /sms     → sends via Twilio (WhatsApp first, SMS fallback)
//
// CORS is open (auth is the x-secret header) so the GitHub-Pages web build and
// the desktop/mobile apps can all reach it.
//
// Bindings / secrets (Cloudflare dashboard → Worker → Settings → Variables):
//   SECRET          shared secret (the app sends it as x-secret)
//   BUCKET          R2 bucket binding (Settings → Bindings → R2 bucket, name BUCKET)
//   TWILIO_SID      Twilio Account SID
//   TWILIO_TOKEN    Twilio Auth Token
//   TWILIO_SMS_FROM e.g. +12025550123
//   TWILIO_WA_FROM  e.g. whatsapp:+14155238886  (optional; enables WhatsApp-first)

const CORS = {
  'access-control-allow-origin': '*',
  'access-control-allow-methods': 'GET, PUT, POST, OPTIONS',
  'access-control-allow-headers': 'content-type, x-secret',
  'access-control-max-age': '86400',
};

export default {
  async fetch(request, env) {
    if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });

    const url = new URL(request.url);
    const secret = request.headers.get('x-secret') || '';
    if (env.SECRET && secret !== env.SECRET) return json({ error: 'unauthorized' }, 401);

    if (url.pathname === '/backup' && request.method === 'PUT') {
      if (!env.BUCKET) return json({ error: 'no BUCKET bound' }, 500);
      const body = await request.text();
      // Guard against an empty/partial write wiping the only cloud copy.
      if (!body || body.length < 2) return json({ error: 'empty body' }, 400);
      await env.BUCKET.put('clinic_state.enc', body);
      return json({ ok: true });
    }

    if (url.pathname === '/backup' && request.method === 'GET') {
      if (!env.BUCKET) return json({ error: 'no BUCKET bound' }, 500);
      const obj = await env.BUCKET.get('clinic_state.enc');
      if (!obj) return json({ error: 'not found' }, 404);
      return new Response(await obj.text(), {
        headers: { 'content-type': 'text/plain', 'cache-control': 'no-store', ...CORS },
      });
    }

    if (url.pathname === '/sms' && request.method === 'POST') {
      const { to, text } = await request.json();
      const number = normalise(to);
      if (!number) return json({ error: 'bad number' }, 400);
      if (!env.TWILIO_SID || !env.TWILIO_TOKEN) return json({ error: 'no provider configured' }, 500);

      // WhatsApp first (if a sender is configured), then fall back to plain SMS.
      if (env.TWILIO_WA_FROM) {
        const r = await twilio(env, env.TWILIO_WA_FROM, `whatsapp:${number}`, text);
        if (r.ok) return json({ ok: true, via: 'whatsapp' });
      }
      if (env.TWILIO_SMS_FROM) {
        const r = await twilio(env, env.TWILIO_SMS_FROM, number, text);
        return json({ ok: r.ok, via: 'sms', status: r.status });
      }
      return json({ error: 'no sender number configured' }, 500);
    }

    return json({ ok: true, note: 'clinic-sync worker' });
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

function json(o, status = 200) {
  return new Response(JSON.stringify(o), { status, headers: { 'content-type': 'application/json', ...CORS } });
}
