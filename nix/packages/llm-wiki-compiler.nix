{
  lib,
  stdenv,
  stdenvNoCC,
  nodejs,
  bun,
  bun2nix,
  makeWrapper,
  extraSources,
}:
let
  pname = "llm-wiki-compiler";
  source = extraSources.${pname};
  # `bun.nix` sits next to the extracted `bun.lock`, so `update-extra-deps`
  # refreshes both together. Its workspace entries are paths relative to the
  # file, but nvfetcher extracts only `bun.lock`; stage the upstream workspace
  # directories beside it.
  bunNix = stdenvNoCC.mkDerivation {
    name = "${pname}-bun-deps";
    buildCommand = ''
      mkdir -p $out
      cp ${builtins.dirOf source.extract."bun.lock"}/bun.nix $out/bun.nix
      cp -r ${source.src}/packages $out/packages
    '';
  };
  packageRoot = "$out/lib/node_modules/${pname}";
in
stdenv.mkDerivation {
  inherit pname;
  inherit (source) src;
  # Upstream tags the lockfile with a `v` prefix; the package version has none.
  version = lib.removePrefix "v" source.version;

  # The hook runs `bun install` in `preBuildPhases`, before `buildPhase`, so
  # node_modules is populated when `bun run build` starts.
  nativeBuildInputs = [
    bun2nix.hook
    makeWrapper
  ];

  bunDeps = bun2nix.fetchBunDeps { bunNix = "${bunNix}/bun.nix"; };
  bunInstallFlags = [ "--frozen-lockfile" ];
  # The hook would map `checkPhase` to `bun test`, which is the upstream suite.
  dontUseBunCheck = true;

  # `bun run build` runs tsup, which builds the two workspace packages before
  # the root CLI facade.
  buildPhase = ''
    runHook preBuild

    bun run build

    runHook postBuild
  '';

  # node_modules keeps bun's relative symlinks to the workspace packages, so
  # both the built packages and node_modules ship next to the root dist.
  installPhase = ''
    runHook preInstall

    mkdir -p ${packageRoot}
    cp -r package.json dist skills node_modules packages ${packageRoot}/

    makeWrapper ${nodejs}/bin/node $out/bin/llmwiki \
      --add-flags ${packageRoot}/dist/cli.js

    runHook postInstall
  '';

  meta = {
    description = "Compile documents into a persistent, cited knowledge wiki for AI agents";
    homepage = "https://github.com/atomicstrata/llm-wiki-compiler";
    license = lib.licenses.mit;
    mainProgram = "llmwiki";
  };
}
