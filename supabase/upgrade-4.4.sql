BEGIN;
CREATE TABLE public.portguide_records (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 module text NOT NULL CHECK(module IN ('asset','maintenance','safety','tenant')),
 owner uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id),
 title text NOT NULL CHECK(length(title) BETWEEN 1 AND 150),
 location text NOT NULL CHECK(length(location)<=150),
 details text NOT NULL CHECK(length(details)<=2000),
 status text NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','active','progress','resolved','published')),
 created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.portguide_records ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.portguide_records FROM anon, authenticated;
GRANT SELECT ON public.portguide_records TO anon, authenticated;
GRANT INSERT ON public.portguide_records TO authenticated;
GRANT UPDATE(status) ON public.portguide_records TO authenticated;
CREATE POLICY tenant_public ON public.portguide_records FOR SELECT TO anon, authenticated USING(module='tenant' AND status='published');
CREATE POLICY internal_read ON public.portguide_records FOR SELECT TO authenticated USING(public.my_role() IN ('operator','admin') OR (public.my_role()='worker' AND module IN ('maintenance','safety') AND owner=auth.uid()));
CREATE POLICY internal_create ON public.portguide_records FOR INSERT TO authenticated WITH CHECK(owner=auth.uid() AND status='draft' AND (public.my_role() IN ('operator','admin') OR (public.my_role()='worker' AND module='safety')));
CREATE POLICY internal_update ON public.portguide_records FOR UPDATE TO authenticated USING(public.my_role() IN ('operator','admin')) WITH CHECK(public.my_role() IN ('operator','admin'));
ALTER PUBLICATION supabase_realtime ADD TABLE public.portguide_records;
COMMIT;