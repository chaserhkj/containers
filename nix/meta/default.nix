{
  perSystem = {pkgs, inputs', ... }: let 
    gomod2nix = inputs'.gomod2nix.packages.default;
    bun2nix = inputs'.bun2nix.packages.default;
  in {
    packages.update-extra-deps = pkgs.writeShellScriptBin "update-extra-deps" ''
      set -ex
      shopt -s nullglob

      export PATH="$PATH:${pkgs.go}/bin"

      gen_lock_files() {
        local src=$1
        if [[ -f $src/go.mod ]] && [[ -f $src/go.sum ]]; then
          (cd $src && ${gomod2nix}/bin/gomod2nix)
        fi
        if [[ -f $src/package-lock.json ]]; then
          ${pkgs.prefetch-npm-deps}/bin/prefetch-npm-deps $src/package-lock.json > $src/npmDepsHash
        fi
        if [[ -f $src/bun.lock ]]; then
          # bun2nix only accepts lockfileVersion 1; bun >= 1.3 stamps 2 with the
          # same `packages` layout (nix-community/bun2nix#110).
          local lock
          lock=$(mktemp)
          sed 's/"lockfileVersion": [23],/"lockfileVersion": 1,/' \
            $src/bun.lock > $lock
          ${bun2nix}/bin/bun2nix -l $lock -o $src/bun.nix
          rm -f $lock
        fi
        for subdir in $src/*; do
          [[ -d $subdir ]] && gen_lock_files $subdir || :
        done
      }

      [[ -f flake.nix ]] || { echo "must be called from flake root" >&2; exit 1; }

      cd nix
      # `--keep-old` keeps the extracted sources nvfetcher did not re-fetch; a
      # plain run deletes them and the lock files derived from them.
      ${pkgs.nvfetcher}/bin/nvfetcher --keep-old
      for src in _sources/sha256-*; do
        gen_lock_files $src
      done
    '';
  };
}