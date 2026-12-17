BEGIN;
-- Existing RLS update policies remain in force. Restrictive policy prevents
-- workers from editing these fields through the newly granted privileges.
-- Workers retain status updates only through existing policies; column grants
-- are shared by authenticated users, so enforce field changes in triggers.
CREATE OR REPLACE FUNCTION public.pg492_guard_edit() RETURNS trigger
LANGUAGE plpgsql SET search_path = public AS $$
BEGIN
 IF current_user IN ('postgres','service_role','supabase_admin') THEN RETURN NEW; END IF;
 IF public.my_role() IN ('operator','admin') THEN RETURN NEW; END IF;
 IF (to_jsonb(NEW) - 'status') IS DISTINCT FROM (to_jsonb(OLD) - 'status') THEN
   RAISE EXCEPTION 'Only operators may edit record details';
 END IF;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS pg492_guard_edit ON public.portguide_records;
CREATE TRIGGER pg492_guard_edit BEFORE UPDATE ON public.portguide_records
FOR EACH ROW EXECUTE FUNCTION public.pg492_guard_edit();
DROP TRIGGER IF EXISTS pg492_guard_edit ON public.cloud_reports;
CREATE TRIGGER pg492_guard_edit BEFORE UPDATE ON public.cloud_reports
FOR EACH ROW EXECUTE FUNCTION public.pg492_guard_edit();
GRANT UPDATE(title,location,details,assignee,due_date) ON public.portguide_records TO authenticated;
GRANT UPDATE(location,description) ON public.cloud_reports TO authenticated;
COMMIT;
