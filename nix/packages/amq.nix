{
  buildGoApplication,
  extraSources,
  lib,
}:
let
  pname = "amq";
  source = extraSources.${pname};
  version = lib.removePrefix "v" source.version;
in
buildGoApplication {
  inherit pname;
  inherit (source) src;
  inherit version;
  # go.mod pins a Go toolchain newer than nixpkgs' default go.
  pwd = source.src;
  modules = builtins.dirOf source.extract."go.sum" + "/gomod2nix.toml";

  # Every cmd main embeds its version through this variable.
  ldflags = [ "-X main.version=${version}" ];

  subPackages = [
    "cmd/amq"
    "cmd/amq-acp"
    "cmd/amq-board"
    "cmd/amq-bridge"
    "cmd/amq-keepalive"
    "cmd/amq-owner-sign"
    "cmd/amq-remote"
  ];

  # The suite binds unix sockets below $HOME and shells out to agent CLIs.
  doCheck = false;

  meta = {
    description = "Messaging between coding agents through a shared directory";
    homepage = "https://github.com/avivsinai/agent-message-queue";
    license = lib.licenses.mit;
    mainProgram = "amq";
  };
}
