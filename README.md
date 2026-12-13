# CI-Cache

Monorepo de CI con Nix Flakes. Su único objetivo es compilar paquetes de
repositorios externos que ya tienen su propio `flake.nix` y subir los binarios
resultantes a la caché binaria gratuita de Cachix **`draxel`**, para que no
haya que compilarlos localmente.

El `flake.nix` de este repositorio no define paquetes propios: solo
re-exporta, bajo `packages.x86_64-linux`, los paquetes de los flakes externos
listados en sus `inputs`.

Paquetes actuales:

<details>
<summary><strong>heronite</strong> - Lanzador de juegos rápido y atractivo para Windows y Linux, desarrollado en Rust</summary>

- **Homepage**: https://github.com/RafaelGoulartB/Heronite
- **Atributo**: heronite heronite-minimal
- **Origen**: github:RafaelGoulartB/Heronite

</details>

## Consumir la caché `draxel`

Con [Cachix](https://cachix.org) instalado, una sola vez:

```bash
cachix use draxel
```

Esto agrega `https://draxel.cachix.org` como substituter y su clave pública
como clave confiable en la configuración de Nix (de forma persistente con
`nix.conf`, o de forma efímera según tu instalación).

Sin Cachix, agregá lo siguiente a tu `nixConfig` (en tu `flake.nix` o en
`~/.config/nix/nix.conf`):

```nix
nixConfig = {
  extra-substituters = [ "https://draxel.cachix.org" ];
  extra-trusted-public-keys = [
    "draxel.cachix.org-1:<clave-publica-de-draxel>"
  ];
};
```

La clave pública exacta se obtiene con `cachix use draxel` o desde la página
de configuración de la caché en <https://app.cachix.org/cache/draxel>.

Luego instalá cualquier paquete como de costumbre (con la referencia a este
flake que corresponda):

```bash
nix run .#heronite
nix build .#heronite-minimal
```

> Si un binario no está en la caché, Nix lo compila localmente; cuando CI lo
> suba, las siguientes instalaciones lo descargarán ya compilado.

## CI

- **`.github/workflows/ci.yml`** — en cada `push` a `main`, `pull_request` y
  ejecución manual: instala Nix (`cachix/install-nix-action`), configura
  Cachix (`cachix/cachix-action`, caché `draxel`, secreto
  `CACHIX_AUTH_TOKEN`) y compila **todos** los paquetes de
  `packages.x86_64-linux` con `nix-fast-build --skip-cached --no-nom`,
  subiendo a Cachix lo que se haya construido. Al usar `--skip-cached` y
  construir el conjunto completo definido en el flake, no hay nada que
  mantener en el YAML cuando se agregan paquetes.
- **`.github/workflows/update.yml`** — diario a las 06:00 UTC (y manual):
  ejecuta `nix flake update`; si `flake.lock` cambió, hace commit/push a
  `main` (`chore: update flake.lock`) y reutiliza `ci.yml` vía
  `workflow_call` para compilar y subir las nuevas versiones. Si no hubo
  cambios (y no fue una ejecución manual), no compila nada.

## Agregar un paquete externo

1. Agregá el repositorio como `input` en `flake.nix`, haciendo que siga a tu
   `nixpkgs` para compartir una sola versión:

   ```nix
   inputs = {
     nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

     mi-paquete = {
       url = "github:<owner>/<repo>";
       inputs.nixpkgs.follows = "nixpkgs";
     };
   };
   ```

   Si el flake externo no tiene input `nixpkgs`, omití la línea `follows`.

2. Re-exportá el/los paquete(s) bajo `packages.x86_64-linux` (agrupados por
   input, con el nombre público que se quiera exponer):

   ```nix
   packages = forAllSystems (system: {
     mi-paquete = mi-paquete.packages.${system}.mi-paquete;
   });
   ```

3. Verificá localmente y commiteá `flake.nix` + `flake.lock`:

   ```bash
   nix flake update
   nix build .#mi-paquete
   ```
