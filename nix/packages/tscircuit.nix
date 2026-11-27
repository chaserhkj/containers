{
  lib,
  stdenv,
  makeWrapper,
  bun,
  bun2nix,
  extraSources,
}:
let
  pname = "tscircuit";
  source = extraSources.${pname};
  # `bun.nix` sits next to the extracted `bun.lock`, so `update-extra-deps`
  # refreshes both together.
  bunNix = builtins.dirOf source.extract."bun.lock" + "/bun.nix";
  packageRoot = "$out/lib/node_modules/${pname}";
in
stdenv.mkDerivation {
  inherit pname;
  inherit (source) src;
  version = lib.removePrefix "v" source.version;

  # The hook runs `bun install` in `preBuildPhases`, before `buildPhase`, so
  # node_modules is populated when `bun run build` starts.
  nativeBuildInputs = [
    bun2nix.hook
    makeWrapper
  ];

  bunDeps = bun2nix.fetchBunDeps { inherit bunNix; };
  bunInstallFlags = [ "--frozen-lockfile" ];
  # The hook would map `checkPhase` to `bun test`, which is the upstream suite.
  dontUseBunCheck = true;

  # `bun run build` runs tsup and the scripts that copy the @tscircuit/runframe
  # and @tscircuit/eval bundles out of node_modules into `dist`.
  buildPhase = ''
    runHook preBuild

    bun run build

    runHook postBuild
  '';

  # `tsci` imports @tscircuit/cli and every runtime dependency from the
  # package-local node_modules, and `@tscircuit/cli` reads
  # TSCIRCUIT_NODE_RUNTIME to skip its own runtime discovery.
  installPhase = ''
    runHook preInstall

    mkdir -p ${packageRoot}
    cp -r package.json cli.mjs globals.d.ts dist node_modules ${packageRoot}/

    for bin in tsci tscircuit; do
      makeWrapper ${bun}/bin/bun $out/bin/$bin \
        --add-flags ${packageRoot}/cli.mjs \
        --prefix PATH : ${lib.makeBinPath [ bun ]} \
        --set-default TSCIRCUIT_NODE_RUNTIME ${bun}/bin/bun
    done

    runHook postInstall
  '';

  meta = {
    description = "Design circuit boards with TypeScript and React";
    homepage = "https://github.com/tscircuit/tscircuit";
    license = lib.licenses.mit;
    mainProgram = "tsci";
  };
}
