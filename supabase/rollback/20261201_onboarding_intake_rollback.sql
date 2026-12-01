-- Rollback for 20261201220000 and 20261201220100: restores the Oct 15 public write path exactly
-- (create-only application RPC, new-file uploads). It never restores anonymous reads.
-- Redeploy the previous front end (main before this change) together with it.
GRANT EXECUTE ON FUNCTION public.submit_restaurant_application(jsonb,jsonb), onboarding_private.submit_application(jsonb,jsonb) TO anon, authenticated, service_role;
DROP POLICY IF EXISTS onboarding_upload_new ON storage.objects;
CREATE POLICY onboarding_upload_new ON storage.objects FOR INSERT TO anon, authenticated
  WITH CHECK (bucket_id IN ('restaurant-images','restaurant-pdfs'));
DROP FUNCTION IF EXISTS public.take_onboarding_intake_slot(text,text);
DROP FUNCTION IF EXISTS onboarding_private.take_intake_slot(text,text);
DROP TABLE IF EXISTS onboarding_private.intake_limits;
