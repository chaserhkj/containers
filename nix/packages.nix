{ inputs, ... }: {
  perSystem =
    {
      pkgs,
      inputs',
      config,
      ...
    }:
    let
      extendedPkgs =
        (pkgs.extend (
          final: prev: {
            inherit (inputs) pyproject-nix pyproject-build-systems uv2nix;
            extraSources = prev.callPackage ./_sources/generated.nix { };
          }
        )).extend
          inputs.gomod2nix.overlays.default;
      inherit (extendedPkgs) callPackage;
    in
    {
      inherit extendedPkgs;
      packages = {
        amq = callPackage ./packages/amq.nix { };
        graphrag = callPackage ./packages/graphrag.nix { };
        openkb = callPackage ./packages/openkb.nix { };
        llm-wiki-compiler = callPackage ./packages/llm-wiki-compiler.nix {
          bun2nix = inputs'.bun2nix.packages.default;
        };
        llama-swap = callPackage ./packages/llama-swap.nix {
          inherit (config.packages) llama-swap-ui;
        };
        llama-swap-ui = callPackage ./packages/llama-swap-ui.nix { };
        openshell = callPackage ./packages/openshell.nix { };
        openshell-desktop = callPackage ./packages/openshell-desktop.nix {
          inherit (config.packages) openshell;
        };
        mozilla-cq = callPackage ./packages/mozilla-cq.nix { };
        tscircuit = callPackage ./packages/tscircuit.nix {
          bun2nix = inputs'.bun2nix.packages.default;
        };
      };
    };
  transposition.extendedPkgs.adHoc = true;
}
