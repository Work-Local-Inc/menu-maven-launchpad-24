-- Run after both 20261201 migrations inside BEGIN / ROLLBACK. Nothing persists; no emails.
-- The honeypot lives in the onboarding-intake function and is checked by the live probe.
SET LOCAL ROLE anon;
DO $$ BEGIN
  BEGIN
    PERFORM public.submit_restaurant_application('{}','{}');
    RAISE EXCEPTION 'Anonymous direct submit allowed';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN
    PERFORM public.take_onboarding_intake_slot('192.0.2.1','submit');
    RAISE EXCEPTION 'Anonymous limit access allowed';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN
    INSERT INTO storage.objects(bucket_id,name) VALUES ('restaurant-images','qa/'||gen_random_uuid());
    RAISE EXCEPTION 'Anonymous direct upload allowed';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SET LOCAL ROLE service_role;
DO $$ DECLARE i int; r jsonb; BEGIN
  FOR i IN 1..10 LOOP
    IF NOT public.take_onboarding_intake_slot('192.0.2.1','submit') THEN RAISE EXCEPTION 'Submission % of 10 refused', i; END IF;
  END LOOP;
  IF public.take_onboarding_intake_slot('192.0.2.1','submit') THEN RAISE EXCEPTION 'Submission limit did not trip at 11'; END IF;
  IF NOT public.take_onboarding_intake_slot('192.0.2.2','submit') THEN RAISE EXCEPTION 'Another network was blocked'; END IF;
  FOR i IN 1..120 LOOP
    IF NOT public.take_onboarding_intake_slot('192.0.2.1','upload') THEN RAISE EXCEPTION 'Upload % of 120 refused', i; END IF;
  END LOOP;
  IF public.take_onboarding_intake_slot('192.0.2.1','upload') THEN RAISE EXCEPTION 'Upload limit did not trip at 121'; END IF;
  IF public.take_onboarding_intake_slot('192.0.2.1','other') THEN RAISE EXCEPTION 'Unknown kind accepted'; END IF;
  r := public.submit_restaurant_application('{"restaurant_name":"ROLLED BACK QA"}','{}');
  IF r->>'id' IS NULL OR r->>'notification_token' IS NULL THEN RAISE EXCEPTION 'Server submit path failed'; END IF;
END $$;
RESET ROLE;
UPDATE onboarding_private.intake_limits SET window_start = now() - interval '61 minutes' WHERE ip = '192.0.2.1';
SET LOCAL ROLE service_role;
DO $$ BEGIN
  IF NOT public.take_onboarding_intake_slot('192.0.2.1','submit') THEN RAISE EXCEPTION 'Window did not reset after an hour'; END IF;
END $$;
RESET ROLE;
SELECT 'PASS: direct anonymous submit/upload closed, limits trip at 11 and 121, other networks unaffected, window resets, server submit passes' AS result;
