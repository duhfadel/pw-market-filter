# Sala de Guerras — iteração 2 (abas + filtros) — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Abas para separar as pts de ataque e defesa (com "Todas"), e filtros (classe, atq≥, def≥) na lista de disponíveis — mantendo a regra de um jogador numa pt só, global entre abas.

**Architecture:** Flutter web + Bloc/Cubit + Supabase. Tudo cabe no `pts jsonb` que já existe (`formacao_guerra`), que passa de uma lista de grupos para `{"abas":[…],"grupos":[{…,"aba":"…"}]}`, com `fromJson` retrocompatível. **Sem migração.**

**Spec:** `docs/superpowers/specs/2026-11-28-sala-de-guerras-abas-design.md`

## Global Constraints

- Flutter web; `lib/` sem `dart:io`. Bloc/Cubit; `setState` só visual local.
- Cores só de `PWColors`. UI pt; comentários/testes en. `Result<T>` tipado.
- Roteamento pelo `MaterialApp`. `flutter analyze` limpo. **Sem migração** (o `jsonb` absorve as abas; `fromJson` retrocompatível com a formação já salva).
- Um jogador numa pt só, **global entre abas** — já é invariante de `FormacaoGuerra.disponiveis`; não quebrar.
- **Não-quebra por tarefa:** campos/parâmetros novos entram como **opcionais com padrão**, para cada tarefa compilar sozinha.

---

### Task 1: Modelo — `aba` nas pts, `abas` na formação, formato jsonb

**Files:**
- Modify: `lib/features/guild/domain/guerra/grupo_guerra.dart`
- Modify: `lib/features/guild/domain/guerra/formacao_guerra.dart`
- Test: `test/guild/guerra/abas_test.dart`

**Interfaces:**
- Produces: `GrupoGuerra` ganha `String aba` (construtor opcional, padrão `'Principal'`; `fromJson` lê `j['aba'] ?? 'Principal'`; `toJson` escreve `aba`), e `GrupoGuerra comAba(String)`. `FormacaoGuerra` ganha `List<String>? abas` no construtor e `List<String> get abasEfetivas` (as `abas` se houver; senão as abas distintas dos grupos, em ordem; senão `['Principal']`); `comGrupo(nome, cor, {String? aba})` (aba → `abasEfetivas.first` quando nula); `novaAba(String)`, `renomearAba(antigo, novo)`, `apagarAba(String)` (move as pts órfãs para a primeira aba restante; nunca zero abas), `ptsDaAba(String)`; e **o par jsonb**: `Map<String,dynamic> paraJsonb()` = `{'abas': abasEfetivas, 'grupos': [grupos.toJson]}`, e `static FormacaoGuerra deJsonb(Object? pts)` que aceita **uma Lista** (formato antigo: só grupos, abas derivadas) **ou um Mapa** (`{abas, grupos}`). `disponiveis`/`moverMembro`/caps **inalterados**.

- [ ] **Step 1: Teste (TDD)** em `test/guild/guerra/abas_test.dart`:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/formacao_guerra.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/grupo_guerra.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/membro_guerra.dart';

void main() {
  test('old jsonb (a bare list of grupos, no abas) loads into one aba', () {
    final velho = [ {'nome': 'Pt 1', 'cor': '#fff', 'membros': []} ];
    final f = FormacaoGuerra.deJsonb(velho);
    expect(f.abasEfetivas, ['Principal']);
    expect(f.grupos.single.aba, 'Principal');
  });
  test('new jsonb round-trips abas and each grupo aba', () {
    final f = FormacaoGuerra(grupos: [
      GrupoGuerra(nome: 'Frente', cor: '#E8707C', aba: 'Ataque', membros: const []),
    ], abas: ['Ataque', 'Defesa']);
    final back = FormacaoGuerra.deJsonb(f.paraJsonb());
    expect(back.abasEfetivas, ['Ataque', 'Defesa']);
    expect(back.grupos.single.aba, 'Ataque');
  });
  test('apagarAba moves its pts to the first remaining aba and never leaves zero abas', () {
    var f = FormacaoGuerra(grupos: [
      GrupoGuerra(nome: 'A', cor: '#fff', aba: 'Ataque', membros: const []),
      GrupoGuerra(nome: 'D', cor: '#fff', aba: 'Defesa', membros: const []),
    ], abas: ['Ataque', 'Defesa']);
    f = f.apagarAba('Ataque');
    expect(f.abasEfetivas, ['Defesa']);
    expect(f.grupos.every((g) => g.aba == 'Defesa'), isTrue);
  });
  test('ptsDaAba filters; disponiveis stays GLOBAL across abas', () {
    final f = FormacaoGuerra(grupos: [
      GrupoGuerra(nome: 'A', cor: '#fff', aba: 'Ataque', membros: [MembroGuerra(jogadorId: 'x')]),
      GrupoGuerra(nome: 'D', cor: '#fff', aba: 'Defesa', membros: const []),
    ], abas: ['Ataque', 'Defesa']);
    expect(f.ptsDaAba('Ataque').single.nome, 'A');
    expect(f.disponiveis(['x', 'y']), ['y']); // 'x' placed in Ataque, gone from the global list
  });
}
```

- [ ] **Step 2: Implementar** os campos/métodos (opcionais com padrão; `deJsonb` detecta `Object? pts is List ? {grupos: pts} : pts as Map`). `apagarAba`/`renomearAba` atualizam a `aba` dos grupos e a lista; `apagarAba` garante ≥1 aba.
- [ ] **Step 3: Rodar e commitar** — `flutter test test/guild/` + `flutter analyze` limpos.
```bash
git add lib/features/guild/domain/guerra test/guild/guerra/abas_test.dart
git commit -m "feat(guerra): abas na formacao (aba por pt, jsonb {abas,grupos} retrocompativel)"
```

---

### Task 2: Repositório — persistir as abas

**Files:**
- Modify: `lib/features/guild/data/formacao_repository.dart`
- Modify: `test/guild/guerra/formacao_repository_test.dart`

**Interfaces:**
- Consumes: `FormacaoGuerra.deJsonb`/`paraJsonb`.
- Produces: `carregar()` passa a usar `FormacaoGuerra.deJsonb(row?['pts'])` (aceita o formato antigo em lista e o novo em mapa); `salvar(f)` grava `'pts': f.paraJsonb()`.

- [ ] **Step 1: Trocar** as duas chamadas (load/save) para `deJsonb`/`paraJsonb`. Confirmar que o fake do teste reflete o novo formato; um teste que carrega um `pts` **em lista** (antigo) ainda devolve a formação certa.
- [ ] **Step 2: Rodar e commitar** — analyze/test limpos.
```bash
git add lib/features/guild/data/formacao_repository.dart test/guild/guerra/formacao_repository_test.dart
git commit -m "feat(guerra): FormacaoRepository persiste as abas (jsonb {abas,grupos})"
```

---

### Task 3: Filtro dos disponíveis (puro)

**Files:**
- Create: `lib/features/guild/ui/guerra/filtro_disponiveis.dart`
- Test: `test/guild/guerra/filtro_disponiveis_test.dart`

**Interfaces:**
- Produces: `List<Jogador> disponiveisFiltrados(List<Jogador> jogadores, {String? classe, int? atkMin, int? defMin})` — filtra por classe (igual), `nivelAtaque >= atkMin`, `nivelDefesa >= defMin`; combina como um *e*; nulos não filtram; um jogador sem o atributo exigido é excluído (não se inventa um zero).

- [ ] **Step 1: Teste (TDD)** — 3 jogadores (classes/atk/def variados): só classe; só atkMin; classe+atkMin juntos; sem filtro devolve todos.
- [ ] **Step 2: Implementar** a função pura (sem Flutter).
- [ ] **Step 3: Rodar e commitar**
```bash
git add lib/features/guild/ui/guerra/filtro_disponiveis.dart test/guild/guerra/filtro_disponiveis_test.dart
git commit -m "feat(guerra): filtro puro dos disponiveis (classe, atq>=, def>=)"
```

---

### Task 4: ViewModel — abas e filtro

**Files:**
- Modify: `lib/features/guild/ui/guerra/sala_view_model.dart`
- Modify: `lib/features/guild/ui/guerra/sala_estado.dart`
- Test: `test/guild/guerra/sala_view_model_test.dart`

**Interfaces:**
- Consumes: `FormacaoGuerra` (abas), `disponiveisFiltrados`.
- Produces: o estado `SalaPronta` ganha a **aba ativa** (`String abaAtiva`, padrão `abasEfetivas.first`) e os campos de filtro (`classe`, `atkMin`, `defMin`); getters `ptsVisiveis` (as da aba ativa, ou todas se a ativa for a sentinela `Todas`) e `disponiveisVisiveis` (os `disponiveis` passados por `disponiveisFiltrados`). Setters novos: `trocarAba(String)` (inclui a sentinela `SalaGuerrasViewModel.todas`), `novaAba(String)`, `renomearAba(a,b)`, `apagarAba(String)`, `moverPtParaAba(int grupo, String aba)`, `setFiltro({classe, atkMin, defMin})`; `novaPt()` passa a criar na **aba ativa** (ou na primeira, se a ativa for `Todas`). Cada um reemite.

- [ ] **Step 1: Teste (TDD)** — carregar com uma formação de 2 abas; `ptsVisiveis` na aba ativa mostra só as dela, em `Todas` mostra todas; `setFiltro(atkMin: 400)` corta os disponíveis; `novaAba`/`apagarAba` mudam `abasEfetivas`; `moverPtParaAba` troca a aba de uma pt. (Concreto.)
- [ ] **Step 2: Implementar** o estado + os setters (via os métodos do modelo; reemitir `SalaPronta`).
- [ ] **Step 3: Rodar e commitar**
```bash
git add lib/features/guild/ui/guerra/sala_view_model.dart lib/features/guild/ui/guerra/sala_estado.dart test/guild/guerra/sala_view_model_test.dart
git commit -m "feat(guerra): VM com aba ativa, filtro e gestao de abas"
```

---

### Task 5: UI — barra de abas e gestão das abas

**Files:**
- Modify: `lib/features/guild/ui/guerra/sala_view.dart`
- Modify: `lib/features/guild/ui/guerra/widgets/cartao_pt.dart`

**Interfaces:**
- Consumes: a VM (abaAtiva, ptsVisiveis, trocarAba, novaAba, renomearAba, apagarAba, moverPtParaAba, novaPt).
- Produces: uma **barra de abas** no topo da grade — `Todas` + cada aba de `abasEfetivas` + **"+ nova aba"** (um diálogo pede o nome). A grade desenha `ptsVisiveis` (as da aba ativa; todas em `Todas`). A aba ativa destacada; renomear/apagar a aba (um menu ou ícones na aba ativa). `"+ nova pt"` cria na aba ativa (na `Todas`, na primeira aba — ou desabilitado com dica). O `CartaoPt` ganha um **seletor de aba** (mover a pt de aba). `PWColors`, responsivo, barra de abas rola na horizontal se não couber (sem overflow).

- [ ] **Step 1** a barra de abas (reemite via `trocarAba`); **Step 2** o "+ nova aba" + renomear/apagar; **Step 3** a grade usa `ptsVisiveis` e o "+ nova pt" respeita a aba; **Step 4** o seletor de aba no `CartaoPt`. Teste de widget: com 2 abas, trocar de aba mostra só as pts dela.
- [ ] **Step 5: Rodar e commitar** — analyze/test limpos; cuidado com overflow da barra.
```bash
git add lib/features/guild/ui/guerra
git commit -m "feat(guerra): barra de abas (Todas/por aba), nova/renomear/apagar, pt muda de aba"
```

---

### Task 6: UI — os filtros na lista de disponíveis

**Files:**
- Modify: `lib/features/guild/ui/guerra/sala_view.dart`

**Interfaces:**
- Consumes: `vm.setFiltro`, `disponiveisVisiveis`.
- Produces: acima da lista da esquerda, os controles de filtro — **Classe** (um seletor das classes presentes), **Atq ≥** e **Def ≥** (campos numéricos) — que chamam `vm.setFiltro(...)`; a lista passa a desenhar `disponiveisVisiveis`.

- [ ] **Step 1** os controles de filtro ligados ao `setFiltro`; **Step 2** a lista usa `disponiveisVisiveis`. Teste de widget: digitar um atq mínimo reduz a lista. **Step 3** analyze/test/`flutter build web` limpos.
```bash
git add lib/features/guild/ui/guerra
git commit -m "feat(guerra): filtros (classe, atq>=, def>=) na lista de disponiveis"
```

---

## Self-Review

- **Cobertura do spec**: aba por pt + abas + jsonb retrocompatível (T1); persistir (T2); filtro puro (T3); VM aba ativa/filtro/gestão (T4); barra de abas + gestão + pt muda de aba (T5); filtros na lista (T6). Unicidade global preservada (T1 crava). Sem migração. ✓
- **Não-quebra**: `aba`/`abas`/`{aba}` entram como opcionais com padrão, então T1 compila sem tocar VM/UI; T4 wira a aba de verdade; T5/T6 a UI.
- **Consistência de tipos**: `deJsonb`/`paraJsonb` (T1) em T2; `disponiveisFiltrados` (T3) em T4; os getters/setters da VM (T4) em T5/T6.
