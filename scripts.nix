{s}: 
{
  ghcidScript = s "dev" "ghcid --command 'cabal new-repl lib:mhsync' --allow-eval --warnings";
  testScript = s "test" "cabal run test:mhsync-tests";
  hoogleScript = s "hgl" "hoogle serve";
}
