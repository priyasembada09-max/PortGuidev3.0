BEGIN;
ALTER TABLE public.portguide_records ADD COLUMN IF NOT EXISTS report_id uuid REFERENCES public.cloud_reports(id), ADD COLUMN IF NOT EXISTS asset_id uuid REFERENCES public.portguide_records(id), ADD COLUMN IF NOT EXISTS assignee uuid REFERENCES auth.users(id), ADD COLUMN IF NOT EXISTS due_date date, ADD COLUMN IF NOT EXISTS likelihood integer CHECK(likelihood BETWEEN 1 AND 5), ADD COLUMN IF NOT EXISTS impact integer CHECK(impact BETWEEN 1 AND 5);
CREATE INDEX IF NOT EXISTS pg47_assignee ON public.portguide_records(assignee);
CREATE INDEX IF NOT EXISTS pg47_report ON public.portguide_records(report_id);
CREATE POLICY pg47_assigned_read ON public.portguide_records FOR SELECT TO authenticated USING (module IN ('maintenance','safety') AND assignee=auth.uid() AND public.my_role()='worker');
CREATE POLICY pg47_assigned_update ON public.portguide_records FOR UPDATE TO authenticated USING (module IN ('maintenance','safety') AND assignee=auth.uid() AND public.my_role()='worker') WITH CHECK (module IN ('maintenance','safety') AND assignee=auth.uid() AND public.my_role()='worker' AND status IN ('progress','resolved'));
CREATE TABLE IF NOT EXISTS public.pg47_events(id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, recipient uuid NOT NULL REFERENCES auth.users(id), message text NOT NULL, created_at timestamptz DEFAULT now());
ALTER TABLE public.pg47_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.pg47_events FROM anon, authenticated;
GRANT SELECT ON public.pg47_events TO authenticated;
CREATE POLICY pg47_events_read ON public.pg47_events FOR SELECT TO authenticated USING(recipient=auth.uid());
CREATE OR REPLACE FUNCTION public.pg47_notify() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
IF TG_TABLE_NAME='cloud_reports' THEN
IF NEW.status IS DISTINCT FROM OLD.status THEN INSERT INTO public.pg47_events(recipient,message) VALUES(NEW.owner,'Status laporan: '||NEW.status); END IF;
ELSE
IF NEW.assignee IS NOT NULL THEN INSERT INTO public.pg47_events(recipient,message) VALUES(NEW.assignee,'Tugas: '||NEW.title||' · '||NEW.status); END IF;
END IF;
RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.pg47_notify() FROM PUBLIC;
CREATE TRIGGER pg47_report_event AFTER UPDATE OF status ON public.cloud_reports FOR EACH ROW EXECUTE FUNCTION public.pg47_notify();
CREATE TRIGGER pg47_record_event AFTER INSERT OR UPDATE OF status ON public.portguide_records FOR EACH ROW EXECUTE FUNCTION public.pg47_notify();
COMMIT;