-- Per-network limits for the public form: 10 applications and 120 uploads per IP per hour.
-- Additive only: the current form keeps working until 20261201220100 closes the direct paths.
CREATE TABLE onboarding_private.intake_limits (
  ip text NOT NULL,
  kind text NOT NULL CHECK (kind IN ('submit','upload')),
  window_start timestamptz NOT NULL DEFAULT now(),
  hits integer NOT NULL DEFAULT 1,
  PRIMARY KEY (ip, kind)
);
REVOKE ALL ON onboarding_private.intake_limits FROM PUBLIC, anon, authenticated;
CREATE FUNCTION onboarding_private.take_intake_slot(p_ip text, p_kind text) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE hit integer;
BEGIN
  IF p_kind IS NULL OR p_kind NOT IN ('submit','upload') OR coalesce(p_ip,'') = '' THEN RETURN false; END IF;
  -- ponytail: fixed hourly window, rows older than a day swept on each call; sliding window if boundary bursts matter.
  DELETE FROM onboarding_private.intake_limits WHERE window_start < now() - interval '1 day';
  INSERT INTO onboarding_private.intake_limits(ip, kind) VALUES (p_ip, p_kind)
  ON CONFLICT (ip, kind) DO UPDATE SET
    window_start = CASE WHEN intake_limits.window_start < now() - interval '1 hour' THEN now() ELSE intake_limits.window_start END,
    hits = CASE WHEN intake_limits.window_start < now() - interval '1 hour' THEN 1 ELSE intake_limits.hits + 1 END
  RETURNING hits INTO hit;
  RETURN hit <= CASE p_kind WHEN 'submit' THEN 10 ELSE 120 END;
END;
$$;
REVOKE ALL ON FUNCTION onboarding_private.take_intake_slot(text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION onboarding_private.take_intake_slot(text,text) TO service_role;
CREATE FUNCTION public.take_onboarding_intake_slot(p_ip text, p_kind text) RETURNS boolean
LANGUAGE sql SECURITY INVOKER SET search_path = '' AS $$
  SELECT onboarding_private.take_intake_slot(p_ip, p_kind);
$$;
REVOKE ALL ON FUNCTION public.take_onboarding_intake_slot(text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.take_onboarding_intake_slot(text,text) TO service_role;
