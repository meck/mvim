{
  pkgs,
  lib,
  config,
  ...
}:
let
  inherit (config.mvim) small;

  # TODO: Remove this override when nixpkgs-unstable has the fix.
  # The hadolint in nixpkgs 7687e73 does not build with GHC 9.12.
  # The version bounds of language-docker and spdx do not accept
  # the time and Cabal-syntax versions in GHC 9.12. These
  # jailbreaks give the same derivation as nixpkgs master on
  # 2026-12-04, thus cache.nixos.org supplies the binary.
  hadolint =
    let
      hl = pkgs.haskell.lib.compose;
      hp = pkgs.haskellPackages.override {
        overrides = _: super: {
          language-docker = hl.doJailbreak super.language-docker;
          spdx = hl.doJailbreak super.spdx;
        };
      };
    in
    hl.justStaticExecutables hp.hadolint;
in
lib.mkMerge [
  {
    # The jailbreaks have no effect when nixpkgs has the same fix.
    # Then the two derivations are equal and this assertion fails.
    assertions = [
      {
        assertion = hadolint.drvPath != pkgs.hadolint.drvPath;
        message = "The hadolint override in none-ls/default.nix is not necessary. Remove it.";
      }
    ];

    plugins.none-ls = {
      enable = true;
      sources = {
        diagnostics = {
          checkmake.enable = true;
          hadolint = {
            enable = true;
            package = hadolint;
          };
          vint.enable = !small;
          protolint.enable = !small;
        };
        formatting = {
          # Formatting fails as the linter complains
          # about the temp file name and renames it.
          # https://github.com/nvimtools/none-ls.nvim/pull/34
          # protolint.enable = !small;
        };
      };
    };
  }

  # NOTE: custom servers does is not configurable thru nixvim atm
  (lib.mkIf (!config.mvim.small) {
    extraConfigLuaPost = builtins.readFile ./oelint-adv.lua;
    extraPackages = [ pkgs.oelint-adv ];
  })
]
