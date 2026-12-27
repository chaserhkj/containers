{
  pkgs,
  lib,
  extraSources,
  symlinkJoin,
}:
let
  pname = "openshell";
  source = extraSources.${pname};
  version = lib.removePrefix "v" source.version;

  mkBuild =
    buildPkgs: cargoBuildFlags: useSystemAwsLc:
    buildPkgs.rustPlatform.buildRustPackage {
      inherit pname version;
      inherit (source) src;
      cargoLock = source.cargoLock."Cargo.lock";

      inherit cargoBuildFlags;

      nativeBuildInputs = with buildPkgs; [
        cmake
        pkg-config
        perl
        rustPlatform.bindgenHook
      ];
      buildInputs =
        lib.optionals useSystemAwsLc [ buildPkgs.aws-lc ]
        ++ [
          buildPkgs.sqlite
          buildPkgs.z3
        ];

      env = {
        OPENSHELL_IMAGE_TAG = version;
        Z3_SYS_Z3_VERSION = buildPkgs.z3.version;
      };

      # The cargo setup hook points cargo at system libraries. The static
      # build has no system aws-lc, so let it compile its dependencies in
      # tree instead.
      dontCargoUseSystemLibs = !useSystemAwsLc;

      postPatch = ''
        substituteInPlace Cargo.toml \
          --replace-fail 'version = "0.0.0"' 'version = "${version}"'
      '';

      doCheck = false;

      meta = {
        description = "Safe, private runtime for autonomous AI agents";
        homepage = "https://github.com/ai-openshell/openshell";
        license = lib.licenses.asl20;
      };
    };

  # GNU binaries for the host.
  host = mkBuild pkgs [
    "--package"
    "openshell-cli"
    "--package"
    "openshell-gateway"
    "--package"
    "openshell-supervisor"
    "--package"
    "openshell-prover-cli"
    "--bins"
  ] true;

  # The sandbox binary runs inside arbitrary workload images, so it is
  # statically linked against musl.
  sandbox = mkBuild pkgs.pkgsStatic [
    "--package"
    "openshell-sandbox"
    "--bins"
  ] false;
in
symlinkJoin {
  name = "${pname}-${version}";
  paths = [
    host
    sandbox
  ];
  passthru = {
    inherit sandbox;
  };
  meta = host.meta // {
    mainProgram = "openshell";
  };
}
