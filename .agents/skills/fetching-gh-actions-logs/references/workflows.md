# Workflows in chaserhkj/containers

Workflow `name:` values and job IDs, from `.github/workflows/`. Use the file name or the `name:` value
with `gh run list -w`.

## `build-weekly.yaml` — name: `Build some service container images weekly`

Triggers: push on `main` (paths under `builder/`, `service/git-server`, `service/git-caddy`,
`service/cpu-ggml-engines`, `service/therock-gufo`, `service/democratic-csi.updated`,
`agent-sandbox/open-terminal`), `workflow_dispatch`, cron `0 0 * * 2,5`.

Jobs:
- `timestamp`
- `build-builder` — Build the builder image
- `build-git-server` — Build the git-server service image
- `build-git-caddy` — Build the git-caddy service image
- `build-democratic-csi` — Build the democratic-csi service image with updated tools
- `build-open-terminal` — Build the open-terminal image
- `build-cpu-ggml-engines` — Build the cpu-ggml-engines image
- `build-therock-gufo` — Build the therock-gufo image

## `build-nix2container.yaml` — name: `Build some nix2container images`

Jobs:
- `build-nfs-ganesha` — Build nfs-ganesha image using nix2container
- `build-amd-ctk` — Build amd-ctk image using nix2container
- `build-term-agents` — Build term-agents image using nix2container
- `build-gha-runner` — Build gha-nix-flake-runner image using nix2container

## `build-the-rock.yaml` — name: `Build container images for therock rocm stack`

Triggers include push and cron. Jobs:
- `timestamp`
- `build-therock-gfx1151` — Build the rock rocm base image for gfx1151 devices

Calls `build-rocm-arch.yaml`.

## `build-rocm-prebuilt.yaml` — name: `repackage prebuilt binaries for rocm stack`

Triggers include push and cron. Jobs:
- `timestamp`
- `build-gfx1151` — Build ROCm images for gfx1151 devices
- `build-gfx103X` — Build ROCm images for gfx103X devices
- `build-gfx110X` — Build ROCm images for gfx110X devices

Calls `build-rocm-arch.yaml`.

## `build-rocm-arch.yaml` — name: `Build ROCm stack images for a single GPU architecture`

`workflow_call` only; invoked by `build-the-rock.yaml` and `build-rocm-prebuilt.yaml`. Its runs do
not appear under this file name in `gh run list`; look under the caller workflow and inspect the
called jobs there. Takes a `gpu_arch` input. Jobs:
- `build-llama-server` — Build the llama server image for `${{ inputs.gpu_arch }}` devices
- `build-sd-cpp` — Build the sd.cpp image for `${{ inputs.gpu_arch }}` devices
- `build-audio-cpp` — Build the audio.cpp image for `${{ inputs.gpu_arch }}` devices
- `build-ggml-engines` — Build the ggml engines image for `${{ inputs.gpu_arch }}` devices
