DROP POLICY IF EXISTS "Public can create GA4 properties" ON public.simple_ga4_properties;
DROP POLICY IF EXISTS "Public can view GA4 properties" ON public.simple_ga4_properties;
DROP POLICY IF EXISTS "Public can view AI processing logs" ON public.ai_processing_logs;
DROP POLICY IF EXISTS "Allow reading automated scraping logs" ON public.automated_scraping_logs;
DROP POLICY IF EXISTS "Public can view scraping logs" ON public.automated_scraping_logs;
DROP POLICY IF EXISTS "Public can subscribe to newsletter" ON public.newsletter_subscribers;
DROP POLICY IF EXISTS "Public can submit feedback" ON public.user_feedback;