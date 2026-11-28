create table if not exists public.mapa_guerra (
  id text primary key,
  estado jsonb not null default '{}'::jsonb,
  salvo_em timestamptz,
  salvo_por uuid references auth.users(id),
  salvo_por_email text
);
-- o mapa é um só: semeia a linha única.
insert into public.mapa_guerra (id, estado) values ('atual', '{}'::jsonb)
  on conflict (id) do nothing;

alter table public.mapa_guerra enable row level security;
create policy mapa_staff_select on public.mapa_guerra
  for select to authenticated using (papel_do(auth.uid()) is not null);
create policy mapa_staff_write on public.mapa_guerra
  for all to authenticated
  using (papel_do(auth.uid()) is not null)
  with check (papel_do(auth.uid()) is not null);
