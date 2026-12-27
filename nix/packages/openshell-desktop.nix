{
  pkgs,
  lib,
  extraSources,
  openshell,
}:
let
  pname = "openshell-desktop";
  source = extraSources.${pname};
  version = lib.removePrefix "v" source.version;

  # The Cargo.lock pins the openshell crates to a git revision. Their build
  # scripts read `proto/` from the repository root, which a vendored single
  # crate cannot provide; fetch the repository at that revision.
  lockLines = lib.splitString "\n" (builtins.readFile source.cargoLock."Cargo.lock".lockFile);
  depLine = lib.findFirst (
    l: lib.hasInfix "git+https://github.com/ai-openshell/openshell#" l
  ) (throw "openshell git dependency not found in Cargo.lock") lockLines;
  openshellRev = builtins.head (builtins.match ".*#([0-9a-f]{40})\".*" depLine);
  # The hash of that revision is the one nvfetcher computed for the desktop
  # lockfile's git dependency.
  openshellSrc = pkgs.fetchFromGitHub {
    owner = "ai-openshell";
    repo = "openshell";
    rev = openshellRev;
    hash = builtins.head (builtins.attrValues source.cargoLock."Cargo.lock".outputHashes);
  };

  # umoci, embedded by the VM driver to assemble guest root filesystems.
  vmRuntimeArchive = extraSources."vm-runtime-${pkgs.stdenv.hostPlatform.system}";
  vmRuntime = pkgs.runCommand "openshell-vm-runtime" { nativeBuildInputs = [ pkgs.zstd ]; } ''
    mkdir -p $out/compressed $out/archive
    tar --zstd --extract --file ${vmRuntimeArchive.src} --directory $out/archive
    zstd -19 -T1 $out/archive/umoci -o $out/compressed/umoci.zst
    zstd --test --quiet $out/compressed/umoci.zst
    cp -L ${openshell}/bin/openshell-supervisor $out/archive/openshell-supervisor
    zstd -19 -T1 $out/archive/openshell-supervisor -o $out/compressed/openshell-supervisor.zst
    zstd --test --quiet $out/compressed/openshell-supervisor.zst
  '';
in
pkgs.rustPlatform.buildRustPackage {
  inherit pname version;
  inherit (source) src;
  cargoLock = source.cargoLock."Cargo.lock";

  cargoBuildFlags = [
    "--package"
    "openshell-desktop"
    "--bin"
    "openshelld"
  ];

  nativeBuildInputs = with pkgs; [
    cmake
    pkg-config
    perl
    rustPlatform.bindgenHook
  ];
  buildInputs = with pkgs; [
    aws-lc
    sqlite
    z3
    zstd
  ];

  env = {
    # The git-vendored openshell crates carry version 0.0.0.
    OPENSHELL_GIT_VERSION = version;
    OPENSHELL_IMAGE_TAG = version;
    OPENSHELL_VM_RUNTIME_COMPRESSED_DIR = "${vmRuntime}/compressed";
  };

  # The vendored openshell crates resolve `../../proto` from their crate
  # directory to the repository root.
  preBuild = ''
    ln -sfn ${openshellSrc}/proto ../proto
  '';

  doCheck = false;

  passthru = {
    sandbox = openshell.sandbox;
  };

  meta = {
    description = "All-in-one OpenShell desktop daemon bundling the gateway, compute drivers, and supervisor";
    homepage = "https://github.com/ai-openshell/desktop";
    license = lib.licenses.asl20;
    mainProgram = "openshelld";
  };
}
