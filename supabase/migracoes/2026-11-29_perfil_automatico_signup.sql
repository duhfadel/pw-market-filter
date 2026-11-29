-- Cria o papel automaticamente quando um login nasce (dashboard/admin API),
-- para que criar contas deixe de depender de um SQL manual. Padrão
-- staff_basico: já sobe imagem e gerencia players; o admin ajusta a exceção
-- no Table Editor. `security definer` para escrever em `perfis` apesar da RLS;
-- `on conflict do nothing` para não colidir com um perfil já semeado.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.perfis (id, papel)
  values (new.id, 'staff_basico')
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
