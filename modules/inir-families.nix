{ config, lib, pkgs, ... }:

let
  cfg = config.programs.inir;
in
{
  options.programs.inir.families = lib.mkOption {
    type = lib.types.listOf (lib.types.enum [ "ii" "waffle" "iris" "nihil" ]);
    default = [ "iris" ];
    example = [ "ii" "waffle" "iris" "nihil" ];
    description = ''
      iNiR desktop families to include in the Nix-managed runtime.
      Waffle and NiHiL automatically include their required Material (ii) family.
    '';
  };

  options.programs.inir.excludedRuntimeDependencies = lib.mkOption {
    type = lib.types.listOf lib.types.package;
    default = [ ];
    example = lib.literalExpression "[ pkgs.blueman ]";
    description = ''
      iNiR runtime packages to omit from environment.systemPackages. Exclude only
      packages you do not use or already provide another way; this can disable
      related shell features. Dependencies still referenced by another package
      may remain in the Nix store closure.
    '';
  };

  config = lib.mkIf cfg.enable {
    programs.inir.package = lib.mkDefault (pkgs.inirWithFamilies {
      inherit (cfg) families excludedRuntimeDependencies;
    });
  };
}
