-- ANDRÉ BARBER SHOP — confirmação de corte realizado
-- Execute no Supabase SQL Editor depois de publicar a atualização do admin.html.
-- O status "completed" registra que o serviço foi realizado.
-- A função só pode ser executada por uma sessão autenticada com app_metadata.role = admin.

CREATE OR REPLACE FUNCTION public.admin_complete_appointment(p_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  changed_count integer;
BEGIN
  IF auth.uid() IS NULL
     OR COALESCE(auth.jwt() -> 'app_metadata' ->> 'role', '') <> 'admin' THEN
    RAISE EXCEPTION 'Acesso administrativo não autorizado'
      USING ERRCODE = '42501';
  END IF;

  UPDATE public.appointments
     SET status = 'completed'
   WHERE id = p_id
     AND status IN ('confirmed', 'rescheduled');

  GET DIAGNOSTICS changed_count = ROW_COUNT;
  RETURN changed_count = 1;
END;
$$;

REVOKE ALL ON FUNCTION public.admin_complete_appointment(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_complete_appointment(uuid) TO authenticated;
