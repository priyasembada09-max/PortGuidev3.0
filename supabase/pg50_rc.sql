BEGIN;
ALTER TABLE public.cloud_reports ADD COLUMN IF NOT EXISTS pg50_lat double precision CHECK (pg50_lat BETWEEN -90 AND 90), ADD COLUMN IF NOT EXISTS pg50_lon double precision CHECK (pg50_lon BETWEEN -180 AND 180);
ALTER TABLE public.portguide_records ADD COLUMN IF NOT EXISTS pg50_lat double precision CHECK (pg50_lat BETWEEN -90 AND 90), ADD COLUMN IF NOT EXISTS pg50_lon double precision CHECK (pg50_lon BETWEEN -180 AND 180), ADD COLUMN IF NOT EXISTS pg50_interval integer CHECK (pg50_interval BETWEEN 1 AND 3650);
CREATE TABLE IF NOT EXISTS public.pg50_audit (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, actor uuid, table_name text NOT NULL, record_id text NOT NULL, operation text NOT NULL, created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.pg50_audit ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.pg50_audit FROM anon, authenticated;
GRANT SELECT ON public.pg50_audit TO authenticated;
CREATE POLICY pg50_audit_manager ON public.pg50_audit FOR SELECT TO authenticated USING (public.my_role() IN ('operator','admin'));
CREATE OR REPLACE FUNCTION public.pg50_audit_write() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
 INSERT INTO public.pg50_audit(actor,table_name,record_id,operation) VALUES(auth.uid(),TG_TABLE_NAME,CASE WHEN TG_OP='DELETE' THEN OLD.id::text ELSE NEW.id::text END,TG_OP);
 RETURN NULL;
END $$;
CREATE TRIGGER pg50_audit_reports AFTER INSERT OR UPDATE OR DELETE ON public.cloud_reports FOR EACH ROW EXECUTE FUNCTION public.pg50_audit_write();
CREATE TRIGGER pg50_audit_records AFTER INSERT OR UPDATE OR DELETE ON public.portguide_records FOR EACH ROW EXECUTE FUNCTION public.pg50_audit_write();
INSERT INTO storage.buckets(id,name,public,file_size_limit,allowed_mime_types) VALUES('pg50-evidence','pg50-evidence',false,5242880,ARRAY['image/jpeg','image/png','image/webp']) ON CONFLICT(id) DO NOTHING;
CREATE POLICY pg50_evidence_insert ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id='pg50-evidence' AND (storage.foldername(name))[1]=auth.uid()::text AND public.my_role() IN ('worker','operator','admin'));
CREATE POLICY pg50_evidence_read ON storage.objects FOR SELECT TO authenticated USING (bucket_id='pg50-evidence' AND ((storage.foldername(name))[1]=auth.uid()::text OR public.my_role() IN ('operator','admin')));
GRANT UPDATE(pg50_lat,pg50_lon) ON public.cloud_reports TO authenticated;
GRANT UPDATE(pg50_lat,pg50_lon,pg50_interval) ON public.portguide_records TO authenticated;
COMMIT;
