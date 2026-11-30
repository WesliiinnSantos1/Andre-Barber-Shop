-- André Barber Shop | Supabase schema
-- Execute este arquivo inteiro no SQL Editor do Supabase.
-- O frontend usa somente a chave anon/public. Nunca exponha service_role.

create extension if not exists pgcrypto;

create table if not exists public.appointments (
  id uuid primary key default gen_random_uuid(),
  full_name text not null,
  phone text not null,
  service text not null,
  price numeric(10,2) not null check (price >= 0),
  date date not null,
  time time not null,
  status text not null default 'confirmed'
    check (status in ('confirmed','rescheduled','cancelled')),
  created_at timestamptz not null default now(),
  constraint appointments_allowed_hour check (
    time in ('08:00','09:00','10:00','11:00','12:00','13:00',
             '14:00','15:00','16:00','17:00','18:00','19:00','20:00')
  )
);

-- A unicidade é garantida no próprio banco: duas requisições simultâneas
-- não conseguem reservar o mesmo dia/horário.
create unique index if not exists appointments_one_active_slot
on public.appointments(date, time)
where status in ('confirmed','rescheduled');

create index if not exists appointments_full_name_idx
on public.appointments(lower(full_name));

alter table public.appointments enable row level security;

-- Nenhum acesso direto à tabela pelo papel público.
drop policy if exists "public can insert appointments" on public.appointments;
drop policy if exists "public can read appointments" on public.appointments;
drop policy if exists "public can update appointments" on public.appointments;
revoke all on public.appointments from anon, authenticated;

-- Catálogo validado no servidor para impedir que o navegador altere o preço.
create or replace function public.service_price(p_service text)
returns numeric
language sql immutable
set search_path = public, pg_temp
as $$
  select case p_service
    when 'Corte Navalhado' then 35
    when 'Corte Social' then 25
    when 'Corte na Máquina' then 30
    when 'Sobrancelha' then 10
    when 'Barba' then 15
    when 'Corte Navalhado + Barba + Sobrancelha' then 55
    when 'Barba + Sobrancelha' then 25
    else null
  end::numeric;
$$;

create or replace function public.get_occupied_times(p_date date)
returns table(time_value time)
language sql stable security definer
set search_path = public, pg_temp
as $$
  select a.time from public.appointments a
  where a.date = p_date and a.status in ('confirmed','rescheduled')
  order by a.time;
$$;

create or replace function public.create_appointment(
  p_full_name text, p_phone text, p_service text, p_date date, p_time time
)
returns jsonb
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare v_id uuid; v_price numeric;
begin
  if length(trim(coalesce(p_full_name,''))) < 5
     or array_length(regexp_split_to_array(trim(p_full_name), '\s+'),1) < 2 then
    raise exception 'Informe nome e sobrenome' using errcode='22023';
  end if;
  if length(regexp_replace(coalesce(p_phone,''), '\D', '', 'g')) not between 10 and 13 then
    raise exception 'Telefone inválido' using errcode='22023';
  end if;
  v_price := public.service_price(p_service);
  if v_price is null then raise exception 'Serviço inválido' using errcode='22023'; end if;
  if p_date < current_date then raise exception 'Data no passado' using errcode='22023'; end if;
  if p_time not in ('08:00','09:00','10:00','11:00','12:00','13:00','14:00','15:00','16:00','17:00','18:00','19:00','20:00') then
    raise exception 'Horário inválido' using errcode='22023';
  end if;
  insert into public.appointments(full_name,phone,service,price,date,time)
  values(trim(regexp_replace(p_full_name,'\s+',' ','g')),
         regexp_replace(p_phone,'\D','','g'),p_service,v_price,p_date,p_time)
  returning id into v_id;
  return (select to_jsonb(a) from public.appointments a where a.id=v_id);
end;
$$;

create or replace function public.lookup_appointments(p_full_name text, p_phone text)
returns setof public.appointments
language sql stable security definer
set search_path = public, pg_temp
as $$
  select a.* from public.appointments a
  where lower(trim(a.full_name)) = lower(trim(regexp_replace(p_full_name,'\s+',' ','g')))
    and a.phone = regexp_replace(p_phone,'\D','','g')
  order by a.date desc, a.time desc;
$$;

create or replace function public.reschedule_appointment(
  p_id uuid, p_full_name text, p_phone text, p_new_date date, p_new_time time
)
returns jsonb
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare v_row public.appointments;
begin
  if p_new_date < current_date then raise exception 'Data no passado' using errcode='22023'; end if;
  if p_new_time not in ('08:00','09:00','10:00','11:00','12:00','13:00','14:00','15:00','16:00','17:00','18:00','19:00','20:00') then
    raise exception 'Horário inválido' using errcode='22023';
  end if;
  update public.appointments a
  set date=p_new_date, time=p_new_time, status='rescheduled'
  where a.id=p_id and lower(trim(a.full_name))=lower(trim(regexp_replace(p_full_name,'\s+',' ','g')))
    and a.phone=regexp_replace(p_phone,'\D','','g')
    and a.status in ('confirmed','rescheduled')
  returning a.* into v_row;
  if not found then raise exception 'Agendamento não encontrado ou não pode ser alterado' using errcode='P0002'; end if;
  return to_jsonb(v_row);
end;
$$;

create or replace function public.cancel_appointment(p_id uuid, p_full_name text, p_phone text)
returns boolean
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare v_count integer;
begin
  update public.appointments a set status='cancelled'
  where a.id=p_id and lower(trim(a.full_name))=lower(trim(regexp_replace(p_full_name,'\s+',' ','g')))
    and a.phone=regexp_replace(p_phone,'\D','','g')
    and a.status in ('confirmed','rescheduled');
  get diagnostics v_count = row_count;
  return v_count=1;
end;
$$;

-- Remova execução pública padrão e conceda somente as funções necessárias.
revoke all on function public.service_price(text) from public, anon, authenticated;
revoke all on function public.get_occupied_times(date) from public, anon, authenticated;
revoke all on function public.create_appointment(text,text,text,date,time) from public, anon, authenticated;
revoke all on function public.lookup_appointments(text,text) from public, anon, authenticated;
revoke all on function public.reschedule_appointment(uuid,text,text,date,time) from public, anon, authenticated;
revoke all on function public.cancel_appointment(uuid,text,text) from public, anon, authenticated;

grant execute on function public.get_occupied_times(date) to anon;
grant execute on function public.create_appointment(text,text,text,date,time) to anon;
grant execute on function public.lookup_appointments(text,text) to anon;
grant execute on function public.reschedule_appointment(uuid,text,text,date,time) to anon;
grant execute on function public.cancel_appointment(uuid,text,text) to anon;

-- Nota: nome + telefone não equivalem a autenticação forte. Para produção
-- com dados pessoais, considere autenticação/OTP ou um backend intermediário,
-- limitação de tentativas e proteção anti-robô. Este modelo evita SELECT/UPDATE
-- irrestritos, mas quem souber exatamente nome e telefone poderá operar a reserva.
