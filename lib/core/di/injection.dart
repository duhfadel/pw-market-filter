import 'package:get_it/get_it.dart';

import '../../features/guild/data/auth_repository.dart';
import '../../features/guild/data/financeiro_repository.dart';
import '../../features/guild/data/fichas_repository.dart';
import '../../features/guild/data/formacao_repository.dart';
import '../../features/guild/data/mapa_repository.dart';
import '../../features/guild/data/staff_repository.dart';
import '../../features/guild/data/jogadores_repository.dart';
import '../../features/guild/ui/financeiro/fin_view_model.dart';
import '../../features/guild/ui/guerra/mapa_view_model.dart';
import '../../features/guild/ui/staff/staff_view_model.dart';
import '../../features/guild/ui/guerra/sala_view_model.dart';
import '../../features/home/data/ao_vivo_repository.dart';
import '../../features/home/ui/ao_vivo_view_model.dart';
import '../../features/home/data/novidade_repository.dart';
import '../../features/home/ui/novidades_view_model.dart';
import '../../features/home/data/visit_repository.dart';
import '../../features/instancias/data/instancias_memoria.dart';
import '../../features/instancias/ui/instancias_view_model.dart';
import '../memoria/browser_memory.dart';
import '../../features/registros/ui/registros_view_model.dart';
import '../../features/registros/data/registro_repository.dart';
import '../../features/home/ui/visit_counter_view_model.dart';
import '../../features/search/ui/search_view_model.dart';
import '../../market/index_repository.dart';
import '../../market/versoes_repository.dart';

final getIt = GetIt.instance;

/// Registered by hand. A handful of services do not justify the codegen an
/// `injectable` setup would bring along.
///
/// **Two marketplaces, two named instances — never two unnamed ones.** GetIt
/// resolves an unnamed `get<T>()` to whichever registration of that type was
/// made last if more than one exists, so a second bare
/// `registerLazySingleton<IndexRepository>()` would silently shadow the
/// first instead of erroring. Keying the second registration by
/// [IndexRepository.pw126] — the same string `IndexRepository.server` and
/// `core/rotas.dart`'s own `pw126` already use — means `getIt<IndexRepository>()`
/// keeps meaning "the 1.8.7 one" exactly as it always has, and every call site
/// written before the 1.2.6 home existed keeps compiling and behaving
/// unchanged. The alternative the brief offered — one factory taking a
/// version parameter — would still need two named entry points to read
/// through, since nothing here builds all its dependencies at a single call
/// site the way `main.dart`'s routing does; naming the two registrations
/// directly is the shorter path to the same place.
void configureDependencies() {
  getIt
    ..registerLazySingleton<IndexRepository>(
      () => IndexRepository(null, IndexRepository.pw187),
    )
    ..registerLazySingleton<IndexRepository>(
      () => IndexRepository(null, IndexRepository.pw126),
      instanceName: IndexRepository.pw126,
    )
    ..registerLazySingleton<IndexRepository>(
      () => IndexRepository(null, IndexRepository.pw144),
      instanceName: IndexRepository.pw144,
    )
    ..registerLazySingleton<VersoesRepository>(VersoesRepository.new)
    ..registerLazySingleton<VisitRepository>(VisitRepository.new)
    ..registerLazySingleton<RegistroRepository>(RegistroRepository.new)
    ..registerLazySingleton<AoVivoRepository>(AoVivoRepository.new)
    ..registerLazySingleton<NovidadeRepository>(NovidadeRepository.new)
    ..registerLazySingleton<AuthRepository>(AuthRepository.new)
    ..registerLazySingleton<JogadoresRepository>(JogadoresRepository.new)
    ..registerLazySingleton<FichasRepository>(FichasRepository.new)
    ..registerLazySingleton<FormacaoRepository>(FormacaoRepository.new)
    ..registerLazySingleton<MapaRepository>(MapaRepository.new)
    ..registerLazySingleton<StaffRepository>(StaffRepository.new)
    ..registerLazySingleton<FinanceiroRepository>(FinanceiroRepository.new)
    ..registerFactory<SearchViewModel>(
      () => SearchViewModel(getIt<IndexRepository>()),
    )
    ..registerFactory<SearchViewModel>(
      () => SearchViewModel(
        getIt<IndexRepository>(instanceName: IndexRepository.pw126),
      ),
      instanceName: IndexRepository.pw126,
    )
    ..registerFactory<SearchViewModel>(
      () => SearchViewModel(
        getIt<IndexRepository>(instanceName: IndexRepository.pw144),
      ),
      instanceName: IndexRepository.pw144,
    )
    // **Uma fábrica e não um singleton**, ao contrário dos repositórios: esta
    // gaveta é de quem está a ler, e um singleton manteria o plano montado
    // em memória depois de alguém sair da tela. A verdade está no
    // `localStorage`, que é relido a cada entrada.
    ..registerFactory<InstanciasViewModel>(
      () => InstanciasViewModel(
        InstanciasMemoria(BrowserMemory.platform(InstanciasMemoria.chave)),
      ),
    )
    ..registerFactory<RegistrosViewModel>(
      () => RegistrosViewModel(getIt<RegistroRepository>()),
    )
    ..registerFactory<NovidadesViewModel>(
      () => NovidadesViewModel(getIt<NovidadeRepository>()),
    )
    ..registerFactory<AoVivoViewModel>(
      () => AoVivoViewModel(getIt<AoVivoRepository>()),
    )
    ..registerFactory<VisitCounterViewModel>(
      () => VisitCounterViewModel(getIt<VisitRepository>()),
    )
    // A fábrica, pela mesma razão do `InstanciasViewModel`: a sala é lida
    // do servidor a cada entrada, e um singleton guardaria uma formação
    // velha na memória depois de quem a editou ter saído da tela.
    ..registerFactory<SalaGuerrasViewModel>(
      () => SalaGuerrasViewModel(
        getIt<FormacaoRepository>(),
        getIt<JogadoresRepository>(),
      ),
    )
    // A fábrica pela mesma razão da sala: o mapa é lido do servidor a cada
    // entrada, e um singleton guardaria posições velhas depois de quem as
    // editou ter saído da tela.
    ..registerFactory<MapaGuerraViewModel>(
      () => MapaGuerraViewModel(
        getIt<FormacaoRepository>(),
        getIt<JogadoresRepository>(),
        getIt<MapaRepository>(),
      ),
    )
    // A fábrica pela mesma razão das duas acima: o livro-caixa é lido do
    // servidor a cada entrada, e um singleton guardaria lançamentos velhos
    // na memória depois de quem os editou ter saído da tela.
    ..registerFactory<FinanceiroViewModel>(
      () => FinanceiroViewModel(
        getIt<FinanceiroRepository>(),
        getIt<JogadoresRepository>(),
      ),
    )
    ..registerFactory<StaffViewModel>(
      () => StaffViewModel(getIt<StaffRepository>()),
    );
}
