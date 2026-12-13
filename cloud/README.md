# Cloud backup + SMS/WhatsApp relay (free)

Two things live in `worker.js`, both free on Cloudflare's free plan:

1. **Cloud backup** — stores the app's already-encrypted snapshot in an R2 bucket.
2. **SMS / WhatsApp relay** — sends messages via Twilio (WhatsApp first, SMS fallback).

## 1. Create the R2 bucket

Cloudflare dashboard → **R2** → *Create bucket* → name it (e.g. `clinic-emr`).

## 2. Create the Worker

Dashboard → **Workers & Pages** → *Create* → *Worker* → name it (e.g. `clinic-sync`) → *Deploy*, then **Edit code** and paste the contents of `worker.js`.

## 3. Add settings

Worker → **Settings**:

- **Variables:** `SECRET` = a long random password (this is what you paste in the app).
- **Bindings → R2 bucket:** variable name `BUCKET`, select `clinic-emr`.
- **Variables (for SMS):**
  - `TWILIO_SID`, `TWILIO_TOKEN`
  - `TWILIO_SMS_FROM` = your Twilio SMS number
  - `TWILIO_WA_FROM` = `whatsapp:<your Twilio WhatsApp number>` (optional)

> Twilio gives a **free trial** (credit) and you can buy a local/cheap number.
> If you prefer a Pakistani bulk-SMS provider instead of Twilio, replace the `twilio()` function with that provider's HTTP API — the app doesn't care, it just calls `/sms`.

## 4. Connect the app

In the app: **Doctor's desk → Data and backup → Cloud sync**:

- **Worker URL** = `https://clinic-sync.<your-name>.workers.dev`
- **Shared secret** = the `SECRET` you set
- Tap **Back up to cloud** / **Restore from cloud**

The payload is AES-encrypted on the device before upload, so the Worker and R2 only ever see ciphertext.

## Notes

- Auto-sync toggle is stored in the app; the app calls `/backup` after saves when enabled.
- The free plan covers 100,000 Worker requests/day and 10 GB of R2 storage — far more than a single clinic needs.
