-- O CHECK de jogadores.status nasceu (iteração 1) só com 'pendente'/'transcrito'.
-- A iteração de Jogadores (fichas, revisar + nota) passou a escrever 'revisar'
-- no app, mas o CHECK nunca foi atualizado — então um print marcado "revisar"
-- falhava calado no banco (descoberto a 27/11 ao transcrever o SteaL via o
-- endpoint /transcricao/salvar, que devolveu 502 "erro ao atualizar jogador").
-- Nenhum teste pegou porque todos usam fakes; nenhum escrevia 'revisar' no banco.
alter table public.jogadores drop constraint if exists jogadores_status_check;
alter table public.jogadores add constraint jogadores_status_check
  check (status in ('pendente','transcrito','revisar'));
