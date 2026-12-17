BEGIN;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS display_name text;
CREATE OR REPLACE FUNCTION public.pg49_worker_directory()
RETURNS TABLE(id uuid, display_name text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$ SELECT p.id, coalesce(nullif(p.display_name,''),'Pekerja '||left(p.id::text,8)) FROM public.profiles p WHERE p.role='worker' AND public.my_role() IN ('operator','admin') $$;
REVOKE ALL ON FUNCTION public.pg49_worker_directory() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.pg49_worker_directory() TO authenticated;
CREATE OR REPLACE FUNCTION public.pg49_set_display_name(n text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$ BEGIN IF auth.uid() IS NULL OR length(trim(n)) NOT BETWEEN 1 AND 80 THEN RAISE EXCEPTION 'Invalid name'; END IF; UPDATE public.profiles SET display_name=trim(n) WHERE id=auth.uid(); END $$;
REVOKE ALL ON FUNCTION public.pg49_set_display_name(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.pg49_set_display_name(text) TO authenticated;
COMMIT;
