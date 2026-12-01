-- Public writes now go only through the onboarding-intake Edge Function (honeypot + per-IP limits).
-- Apply only after that function and the matching front end are live. Never reopens anonymous reads.
REVOKE EXECUTE ON FUNCTION public.submit_restaurant_application(jsonb,jsonb) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION onboarding_private.submit_application(jsonb,jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.submit_restaurant_application(jsonb,jsonb), onboarding_private.submit_application(jsonb,jsonb) TO service_role;
DROP POLICY IF EXISTS onboarding_upload_new ON storage.objects;
