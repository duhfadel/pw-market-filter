/// The largest character-sheet print the panel accepts, in bytes. Enforced in
/// the app — the `prints` bucket has no server-side limit — in two places that
/// must agree: the form (to enable "salvar") and the view model (before the
/// upload). One source so the two can never diverge.
const int limitePrintBytes = 2 * 1024 * 1024; // 2 MB
