{ self }:
{ config, lib, pkgs, ... }:
let
  cfg = config.services.waybar-waktusolat;
  defaultPkg = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  options.services.waybar-waktusolat = {
    enable = lib.mkEnableOption "Waybar Waktu Solat user service for Wayland sessions";

    package = lib.mkOption {
      type = lib.types.package;
      default = defaultPkg;
      description = "Package providing the waybar-waktusolat executable.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    systemd.user.services.waybar-waktusolat = {
      description = "Waybar Waktu Solat status bar";
      documentation = [ "https://github.com/Alexays/Waybar" ];
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      wantedBy = [ "graphical-session.target" ];

      # Make waybar-waktusolat.service runs automatically in Wayland sessions (KDE Plasma Wayland, Niri, River, Labwc, etc.) only,
      # and stays cleanly inactive in X11/XOrg (XMonad, etc.).
      unitConfig = {
        ConditionEnvironment = "WAYLAND_DISPLAY";
      };

      serviceConfig = {
        Type = "simple";
        ExecStart = "${cfg.package}/bin/waybar-waktusolat";
        Restart = "on-failure";
        RestartSec = 2;
      };
    };
  };
}
