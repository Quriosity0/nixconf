{
  description = "Qurioisty's configuration flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    inir = {
      url = "github:snowarch/inir/v3.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    inir-hub = {
      url = "github:snowarch/inir-hub";
      flake = false;
    };
    inir-cli = {
      url = "github:snowarch/inir-cli/v0.2.22";
      flake = false;
    };
    inir-accel = {
      url = "github:snowarch/inir-accel/v0.1.6";
      flake = false;
    };
    proxy-suite = {
      url = "github:FUFSoB/proxy-suite-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixcord = {
      url = "github:4evy/nixcord";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";
  };

  outputs = inputs@{ nixpkgs, home-manager, nur, inir, proxy-suite, nixcord, nix-cachyos-kernel, ... }:
    let
      system = "x86_64-linux";
    in
    {
      nixosConfigurations."asuspc" = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs; };
        modules = [
          ({ pkgs, ... }: {
            nixpkgs.overlays = [
              nix-cachyos-kernel.overlays.pinned
            ];
          })

          {
            nixpkgs.overlays = [
              nur.overlays.default
              (final: _prev: {
                inir-cli = final.buildGoModule {
                  pname = "inir-cli";
                  version = "unstable-${inputs.inir-cli.shortRev}";
                  src = inputs.inir-cli;
                  vendorHash = "sha256-dc8xjxjblPdJM0hQ6ndYd2SEd3Q777Edj8bYgeJ18Dg=";
                  subPackages = [ "cmd/inir" ];
                  ldflags = [
                    "-X github.com/snowarch/inir-cli/internal/buildinfo.Version=unstable-${inputs.inir-cli.shortRev}"
                    "-X github.com/snowarch/inir-cli/internal/buildinfo.Commit=${inputs.inir-cli.shortRev}"
                  ];
                  meta = {
                    description = "Command-line interface for iNiR";
                    homepage = "https://github.com/snowarch/inir-cli";
                    license = final.lib.licenses.gpl3Only;
                    mainProgram = "inir";
                    platforms = final.lib.platforms.linux;
                  };
                };

                inir-accel = final.rustPlatform.buildRustPackage {
                  pname = "inir-accel";
                  version = (builtins.fromTOML (builtins.readFile "${inputs.inir-accel}/Cargo.toml")).workspace.package.version;
                  src = inputs.inir-accel;
                  cargoLock.lockFile = "${inputs.inir-accel}/Cargo.lock";
                  cargoBuildFlags = [ "-p" "inir-accel" ];
                  cargoTestFlags = [ "-p" "inir-core" "-p" "inir-accel" ];
                  postInstall = ''
                    install -Dm644 LICENSE "$out/share/licenses/inir-accel/LICENSE"
                    install -Dm644 LICENSE-GPL "$out/share/licenses/inir-accel/LICENSE-GPL"
                  '';
                  meta = {
                    description = "Native accelerators for iNiR";
                    homepage = "https://github.com/snowarch/inir-accel";
                    license = final.lib.licenses.lgpl3Only;
                    mainProgram = "inir-accel";
                    platforms = final.lib.platforms.linux;
                  };
                };

                inirWithFamilies = args@{ families, excludedRuntimeDependencies ? [ ] }:
                  let
                    base = inputs.inir.packages.${system}.inir;
                    familyInfo = {
                      ii = { };
                      waffle = { requires = [ "ii" ]; };
                      iris = { };
                      nihil = { requires = [ "ii" ]; };
                    };
                    requested = final.lib.unique args.families;
                    families = final.lib.unique (
                      final.lib.concatMap (family:
                        (familyInfo.${family}.requires or [ ]) ++ [ family ]
                      ) requested
                    );
                    excludedRuntimeDependencyPaths = map toString excludedRuntimeDependencies;
                    runtimeDependencies = final.lib.filter
                      (dependency: !(builtins.elem (toString dependency) excludedRuntimeDependencyPaths))
                      base.passthru.runtimeDependencies;
                    installFamily = family: ''
                      mkdir -p "$runtime/modules/${family}"
                      cp -a "${inputs.inir-hub}/families/${family}/." "$runtime/modules/${family}/"
                    '';
                  in
                  final.stdenvNoCC.mkDerivation {
                    pname = "inir-with-families";
                    version = "${base.version}-hub-${builtins.substring 0 7 inputs.inir-hub.rev}-${final.lib.concatStringsSep "-" families}";
                    passthru = base.passthru // { inherit runtimeDependencies; };
                    dontUnpack = true;
                    nativeBuildInputs = [ final.makeWrapper ];
                    installPhase = ''
                      runtime="$out/share/quickshell/inir"
                      mkdir -p "$runtime" "$out/bin"
                      cp -a ${base}/share/quickshell/inir/. "$runtime/"
                      chmod u+w "$runtime" "$runtime/modules"
                      chmod u+w "$runtime/defaults/niri/config.d"
                      chmod u+w "$runtime/scripts" "$runtime/sdata/subcmd-install" "$runtime/sdata/lib"
                      for theme_file in \
                        "$runtime/defaults/niri/config.d/40-environment.kdl" \
                        "$runtime/scripts/inir" \
                        "$runtime/sdata/subcmd-install/3.files.sh" \
                        "$runtime/sdata/lib/functions.sh" \
                        "$runtime/sdata/lib/doctor.sh"; do
                        if [ -f "$theme_file" ]; then
                          chmod u+w "$theme_file"
                        fi
                      done
                      sed -i 's/QT_QPA_PLATFORMTHEME "kde"/QT_QPA_PLATFORMTHEME "qt5ct"/g; s/QT_QPA_PLATFORMTHEME "qt6ct"/QT_QPA_PLATFORMTHEME "qt5ct"/g' \
                        "$runtime/defaults/niri/config.d/40-environment.kdl" \
                        "$runtime/scripts/inir" \
                        "$runtime/sdata/subcmd-install/3.files.sh" \
                        "$runtime/sdata/lib/functions.sh" \
                        "$runtime/sdata/lib/doctor.sh"
                      sed -i 's/export QT_QPA_PLATFORMTHEME=kde/export QT_QPA_PLATFORMTHEME=qt5ct/g' "$runtime/scripts/inir"
                      # wf-recorder does not support the stale standalone -t argument.
                      chmod u+w "$runtime/scripts/videos" "$runtime/scripts/videos/record.sh"
                      sed -i '/^[[:space:]]*-t[[:space:]]*$/d' "$runtime/scripts/videos/record.sh"
                      ${final.lib.concatMapStringsSep "\n" installFamily families}
                      if [ -e "$runtime/plugins.list" ]; then
                        chmod u+w "$runtime/plugins.list"
                      fi
                      printf '%s\n' '${final.lib.concatStringsSep "\n" families}' > "$runtime/plugins.list"
                      cp ${base}/bin/inir "$out/bin/inir-base"
                      substituteInPlace "$out/bin/inir-base" \
                        --replace-fail "${base}/share/quickshell/inir" "$runtime"
                      makeWrapper "$out/bin/inir-base" "$out/bin/inir" \
                        --set INIR_SYSTEM_RUNTIME_DIR "$runtime" \
                        --set INIR_FALLBACK_SYSTEM_RUNTIME_DIR "$runtime" \
                        --set INIR_QS_BIN "${base.passthru.prebuilt.qs-rs}/runtime/${base.passthru.prebuilt.qs-rs.version}/bin/qs" \
                        --set INIR_ACCEL "${final.inir-accel}/bin/inir-accel" \
                        --set INIR_QT_QPA_PLATFORMTHEME "qt5ct" \
                        --set INIR_QT_STYLE_OVERRIDE "Darkly" \
                        --prefix PATH : "${final.lib.makeBinPath [ final.libsecret final.swayidle ]}"
                    '';
                    meta = {
                      description = "iNiR with selected desktop families";
                      homepage = "https://inir.space/";
                      license = final.lib.licenses.gpl3Only;
                      mainProgram = "inir";
                      platforms = final.lib.platforms.linux;
                    };
                  };
              })
            ];
          }
          proxy-suite.nixosModules.default
          inir.nixosModules.default
          ./modules/inir-families.nix
          { imports = builtins.attrValues nur.legacyPackages.${system}.repos.quriosity.nixosModules; }
          ./configuration.nix
          ./modules/proxy-suite.nix

          home-manager.nixosModules.home-manager
          ({ config, ... }: {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "hm-bak";
            home-manager.extraSpecialArgs = { inherit inputs; };
            home-manager.sharedModules = builtins.attrValues nur.legacyPackages.${system}.repos.quriosity.homeModules;
            home-manager.users.quriosity = {
              imports = [ (import ./home.nix) ];
              home.file.".local/bin/inir" = {
                source = "${config.programs.inir.package}/bin/inir";
                force = true;
              };
            };
          })
        ];
      };
    };
}