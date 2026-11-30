-- ANDRÉ BARBER SHOP — configuração segura do painel administrativo
-- 1) No Supabase Dashboard, abra Authentication > Users e localize o usuário do André.
-- 2) Edite o campo User Metadata? NÃO. Edite APP METADATA do usuário para:
--    {"role":"admin"}
--    App Metadata é controlada pelo servidor e não pelo próprio usuário.
-- 3) Depois de salvar, saia e entre novamente no painel para renovar a sessão.
--
-- Esta função só retorna dados quando o JWT autenticado contém app_metadata.role = 'admin'.
-- Não use a service_role key no navegador.

CREATE OR REPLACE FUNCTION public.admin_list_appointments()
RETURNS TABLE (
  id uuid,
  full_name text,
  phone text,
  service text,
  price numeric,
  date date,
  time time without time zone,
  status text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF auth.uid() IS NULL
     OR COALESCE(auth.jwt() -> 'app_metadata' ->> 'role', '') <> 'admin' THEN
    RAISE EXCEPTION 'Acesso administrativo não autorizado'
      USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT a.id, a.full_name, a.phone, a.service, a.price, a.date, a.time, a.status
  FROM public.appointments AS a
  ORDER BY a.date DESC, a.time DESC;
END;
$$;

REVOKE ALL ON FUNCTION public.admin_list_appointments() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_list_appointments() TO authenticated;
