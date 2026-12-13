# AGENTS.md

## What this repo is

- Pure re-export flake: it defines **no packages of its own**. `flake.nix`
  only re-exports external flakes under `packages.x86_64-linux`.
  No devenv, no overlays, no NixOS modules — don't add them to "improve" it.
- Sole purpose of CI: build those external packages and push binaries to the
  Cachix cache `draxel`.
- `x86_64-linux` only. Upstream (e.g. Heronite) exposes only that system;
  don't add `aarch64-linux` without first confirming the upstream flake
  actually provides `packages.aarch64-linux.<name>`.

## Adding an external package

1. Add it as an `input` in `flake.nix` with
   `inputs.nixpkgs.follows = "nixpkgs"` (omit `follows` only if the upstream
   flake has no `nixpkgs` input).
2. Re-export it grouped by input under `packages`:
   `name = <input>.packages.${system}.<attr>;`
3. Regenerate and commit **`flake.nix` and `flake.lock` together**:
   `nix flake update`, then verify (below).
4. **Do not edit any workflow.** `nix-fast-build` discovers every attribute
   of `packages.x86_64-linux` automatically.

## Commands

There is no test suite, linter, or formatter configured in this repo.
Cheap-to-expensive verification, in order:

```bash
# List exported packages (fast; do this first)
nix eval .#packages.x86_64-linux --apply builtins.attrNames --json

# Resolve one package without building it (fast)
nix build --dry-run .#heronite-minimal

# Build one package (expensive — Rust builds; only when necessary)
nix build .#heronite-minimal

# Validate workflow YAML syntax/semantics
nix run nixpkgs#actionlint -- .github/workflows/ci.yml .github/workflows/update.yml
```

- Untracked files are invisible to Nix in a git tree (`Path 'flake.nix' ...
  is not tracked by Git`). Run `git add -N <file>` (or `git add`) for new
  files before `nix` commands, or evaluation fails mysteriously.
- `warning: ignoring untrusted flake configuration setting ...` locally is
  expected (untrusted user): `nixConfig` substituters/keys are ignored
  unless `--accept-flake-config` / trusted. Not a bug in the flake.

## CI wiring — do not break

- `ci.yml` builds everything with
  `nix run nixpkgs#nix-fast-build -- --skip-cached --no-nom`.
  The Cachix setup step must stay **before** the build: `--skip-cached` and
  the push-to-cache both depend on it. Uploads need the repo secret
  `CACHIX_AUTH_TOKEN` (absent on fork PRs).
- `update.yml`'s push uses `GITHUB_TOKEN`, which does **not** trigger
  `ci.yml`'s `push` workflow — that's why `update.yml` has an explicit
  `build` job calling `ci.yml` via `workflow_call` with `secrets: inherit`.
  Don't remove it or "simplify" it away.
- Keep the `ref` plumbing: `update` outputs `sha` (HEAD after any lockfile
  commit) → `build` passes it as `ci.yml`'s `workflow_call.inputs.ref` →
  checkout uses `inputs.ref || github.sha`. Without it, `build` compiles the
  pre-update commit because `github.sha` predates the push. Empty `ref`
  (direct push/PR/manual) must fall back, not fail.
- `build` runs only when `updated == 'true'` **or** the event is
  `workflow_dispatch` (manual runs update first, then force-build either way).
- `update.yml` is serialized by a `concurrency` group; concurrent runs would
  race pushing to `main`. Keep it.
- Detection of lockfile changes uses `git status --porcelain -- flake.lock`
  (not `git diff`) so a previously untracked `flake.lock` is also caught.

## nixConfig gotcha

- `extra-trusted-public-keys` entries are single-prefixed:
  `"draxel.cachix.org-1:<base64-key>"` — the exact string `cachix use draxel`
  prints. Don't paste that whole string behind an existing
  `draxel.cachix.org-1:` prefix (double prefix = key never trusted).

## Docs

- `README.md` (Spanish) is the user-facing doc: cache consumption and the
  "add external package" steps. When adding a package, also add a row/entry
  there — keep the flake grouping comment and the README table in sync.
