{
  description = "Standalone Waybar Waktu Solat launcher with Fira Mono for Powerline (9pt, bold)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        fontConf = pkgs.makeFontsConf {
          fontDirectories = with pkgs; [
            powerline-fonts
            font-awesome
          ];
        };
        scriptDir = ./scripts;
      in
      {
        devShells.default = pkgs.mkShell {
          packages = with pkgs; [
            waybar
            powerline-fonts
            font-awesome
            fontconfig
          ];

          shellHook = ''
            export FONTCONFIG_FILE="${fontConf}"
          '';
        };

        packages = rec {
          waybar-waktusolat = pkgs.writeShellApplication {
            name = "waybar-waktusolat";
            runtimeInputs = with pkgs; [
              bash
              waybar
              powerline-fonts
              font-awesome
              coreutils
              jq
            ];
            text = ''
              export PATH="${pkgs.bash}/bin:${pkgs.coreutils}/bin:${pkgs.jq}/bin:$PATH"
              export FONTCONFIG_FILE="${fontConf}"
              export WAKTUSOLAT_SCRIPT_DIR="${scriptDir}"
              exec waybar -c "${./topbar.jsonc}" -s "${./style.css}" "$@"
            '';
          };
          default = waybar-waktusolat;
        };
      })
    // {

      # Expose nixosModules
      nixosModules = rec {
        waybar-waktusolat = import ./nixos/module.nix { inherit self; };
        default = waybar-waktusolat;
      };

    };
}
