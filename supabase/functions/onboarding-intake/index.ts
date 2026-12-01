import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.55.0';

// The only public write path: new applications and upload slots, counted per IP on the server.
// Limits live in take_onboarding_intake_slot (10 submissions, 120 uploads per IP per hour).
// ponytail: 120 not 60 because a failed submit re-uploads every file; a retry must not lock out a rep.
const headers = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Content-Type': 'application/json',
};
const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), { status, headers });
const TOO_MANY = 'Too many requests from this network in the last hour. Please try again later.';
const BUCKETS = ['restaurant-images', 'restaurant-pdfs'];

// Cloudflare sets cf-connecting-ip itself; a caller can prepend to x-forwarded-for, so that is fallback only.
const clientIp = (req: Request) =>
  (req.headers.get('cf-connecting-ip') || (req.headers.get('x-forwarded-for') || '').split(',')[0]).trim();

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response(null, { headers });
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);
  try {
    const body = await req.json();
    const ip = clientIp(req);
    if (!ip) return json({ error: 'Request rejected.' }, 400);
    const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
    const slot = async (kind: 'submit' | 'upload') => {
      const { data, error } = await admin.rpc('take_onboarding_intake_slot', { p_ip: ip, p_kind: kind });
      if (error) throw error;
      return data === true;
    };

    if (body?.action === 'submit') {
      // Honeypot: a field people never see. Anything typed there is a bot; nothing is saved.
      if (typeof body.hp !== 'string' || body.hp !== '') return json({ error: 'Request rejected.' }, 400);
      if (!(await slot('submit'))) return json({ error: TOO_MANY }, 429);
      const { data, error } = await admin.rpc('submit_restaurant_application', {
        p_fields: body.fields ?? {}, p_lists: body.lists ?? {},
      });
      if (error?.code === '22023') return json({ error: error.message }, 400);
      if (error) throw error;
      return json(data);
    }

    if (body?.action === 'sign-upload') {
      const { bucket, folder, ext } = body;
      if (!BUCKETS.includes(bucket) || !/^[a-z0-9-]{1,40}$/.test(folder) || !/^[a-z0-9]{1,5}$/i.test(ext)) {
        return json({ error: 'Invalid upload.' }, 400);
      }
      if (!(await slot('upload'))) return json({ error: TOO_MANY }, 429);
      // The server picks the name, so a visitor only ever creates a new file; bucket size/type limits still apply.
      const { data, error } = await admin.storage.from(bucket)
        .createSignedUploadUrl(`${folder}/${crypto.randomUUID()}.${ext.toLowerCase()}`);
      if (error || !data) throw error ?? new Error('No upload slot');
      return json({ path: data.path, token: data.token });
    }

    return json({ error: 'Unknown action' }, 400);
  } catch {
    return json({ error: 'The form is temporarily unavailable. Please try again shortly.' }, 503);
  }
});
