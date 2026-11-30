# waybar-waktusolat

A standalone, reproducible **Waybar** status bar packaged as a **Nix Flake** to display **Waktu Solat** (prayer times) across any Wayland desktop environment, compositor, or window manager on NixOS.

![Waybar Waktu Solat screenshot](./waybar-waktusolat.png)

## 1. Background & Motivation

This project started from a practical need on **NixOS**: keeping a reliable, always-visible **Waktu Solat** (prayer time) status bar across different Wayland sessions without rewriting bar configurations for every compositor or desktop environment.

After previously using `xmobar` for prayer-time reminders in X11 (`xmonad`) and switching between Wayland environments (such as **KDE Plasma Wayland**, **Niri**, **River**, and **Labwc**), I realized that it would be better to build a standalone, reproducible **Waybar** package driven by `systemd` (`graphical-session.target`) and **Nix Flakes**. Packaging `waybar-waktusolat` as its own flake makes the bar portable, declarative, and consistent across hosts.

## 2. Features

- **Self-contained Nix package:** Bundles `waybar`, `topbar.jsonc`, `style.css`, and `scripts/waktusolat.sh` with an isolated Fontconfig setup.
- **Consistent typography:** Configured globally with **Fira Mono for Powerline** (`9pt`, **bold**) and **FontAwesome** icon fallback.
- **Compositor-agnostic:** Works on any Wayland compositor supporting `wlr-layer-shell` (Niri, River, Labwc, KDE Plasma Wayland, Sway, etc.).
- **NixOS module + systemd user unit:** Integrates cleanly with `graphical-session.target` for automatic startup and clean shutdown per user session.
- **Developer-ready:** Includes a `devShell` activated automatically via `direnv` (`use flake`).

---

## 3. Repository Structure

```text
~/src/waybar-waktusolat/
├── .envrc                        # direnv integration (`use flake`)
├── .gitignore                    # Ignores /result and .direnv/
├── README.md                     # Project documentation (end-user & developer)
├── flake.nix                     # Flake inputs, package, devShell, and nixosModules
├── topbar.jsonc                  # Waybar layout and custom/waktusolat module config
├── style.css                     # Waybar GTK CSS styling (Fira Mono for Powerline 9pt bold)
├── nixos/
│   └── module.nix                # NixOS module (`services.waybar-waktusolat`)
├── systemd/
│   └── waybar-waktusolat.service # Reference systemd user unit
└── scripts/
    └── waktusolat.sh             # Prayer-time JSON generator script (1s interval)
```

## 4. End-User Guide

### 4.1 Quick Test Without Installing

Run directly from the local flake repository inside any active Wayland session:

```Bash
nix run ~/src/waybar-waktusolat
```

Or build and run the local result binary:

```Bash
cd ~/src/waybar-waktusolat
nix build
./result/bin/waybar-waktusolat
```

### 4.2 Wiring into a NixOS Host Configuration

#### 4.2.1 Step A: Add `waybar-waktusolat` to Your NixOS Flake Inputs

In your system configuration's root `flake.nix` (for example, `nixconfig-NajibMalaysia/flake.nix`):

```Nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    flake-parts.url = "github:hercules-ci/flake-parts";

    waybar-waktusolat = {
      url = "path:/home/najib/src/waybar-waktusolat";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #
    # OR
    #
    # To test your system with the local path override flags
    #   nh os build . -- --override-input waybar-waktusolat path:/home/najib/src/waybar-waktusolat
    #   nh os test  . -- --override-input waybar-waktusolat path:/home/najib/src/waybar-waktusolat
    #   nh os test  . -- --override-input waybar-waktusolat path:/home/najib/src/waybar-waktusolat --option build-dir /var/cache/nix-build
    #
    # To get latest update from github
    #   nix flake update waybar-waktusolat
    #
    # To show the service status
    #   systemctl  --user status waybar-waktusolat.service
    #
    #waybar-waktusolat.url = "github:mnajib/waybar-waktusolat";

  };

  outputs = inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" ];

      flake.nixosConfigurations.nyxora = inputs.nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/nyxora/default.nix
        ];
      };
    };
}
```

#### 4.2.2 Step B: Import the NixOS Module and Enable the Service

In your host module (for example, `hosts/nyxora/default.nix`):

```Nix
{ inputs, ... }:
{
  imports = [
    inputs.waybar-waktusolat.nixosModules.default
  ];

  services.waybar-waktusolat.enable = true;
}
```

#### 4.2.3 Step C: Lock and Rebuild

Ensure all files in `~/src/waybar-waktusolat` are staged in Git (Nix flakes ignore untracked local files), then update the lockfile and switch your system:

```Bash
git -C ~/src/waybar-waktusolat add .
nix flake lock --update-input waybar-waktusolat
sudo nixos-rebuild switch --flake .#nyxora
```

### 4.3 NixOS Module Options Reference

| Option | Type | Default | Description |
| :--- | :--- | :--- | :-- |
| `services.waybar-waktusolat.enable` | `bool` | `false` | Enables the `waybar-waktusolat` package and `systemd.user.services.waybar-waktusolat`. |
| `services.waybar-waktusolat.package` | `package` | `self.packages.${system}.default` | Package providing the `waybar-waktusolat` executable. |

### 4.4 Compositor & Desktop Environment Setup

`systemd.user.services.waybar-waktusolat` binds to `graphical-session.target` (`PartOf=`, `After=`, `WantedBy=`). Ensure your Wayland session exports `WAYLAND_DISPLAY` and starts `graphical-session.target`:

#### 4.4.1 Niri (Automatic on NixOS)

When enabled with `programs.niri.enable = true;`, `niri-session` imports `WAYLAND_DISPLAY` and starts `graphical-session.target` automatically. Do not add `spawn-at-startup "waybar-waktusolat"` to `~/.config/niri/config.kdl`, or two instances will run.

#### 4.4.2 KDE Plasma Wayland (Automatic on NixOS)

When enabled with `services.desktopManager.plasma6.enable = true;`, Plasma's systemd session integration imports `WAYLAND_DISPLAY` and starts `graphical-session.target` automatically. Do **not** add an XDG autostart entry in `~/.config/autostart/`.

#### 4.4.3 River (`~/.config/river/init`)

Add the following block near the top of your executable `~/.config/river/init` (`chmod +x ~/.config/river/init`):

```Bash
#!/bin/sh

export XDG_CURRENT_DESKTOP=river

if command -v dbus-update-activation-environment >/dev/null 2>&1; then
    dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP
fi

systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP
systemctl --user start graphical-session.target
```

#### 4.4.4 Labwc (`~/.config/labwc/autostart`)

Add the following lines to `~/.config/labwc/autostart`:

```Bash
export XDG_CURRENT_DESKTOP=labwc

if command -v dbus-update-activation-environment >/dev/null 2>&1; then
    dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP
fi

systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP
systemctl --user start graphical-session.target
```

### 4.5 Verification & Troubleshooting

#### 4.5.1 Check systemd service status:

```Bash
systemctl --user status waybar-waktusolat.service
```

#### 4.5.2 Inspect recent logs:

```Bash
journalctl --user -u waybar-waktusolat.service -n 30
```

#### 4.5.3 Verify Wayland environment variables in systemd:

```Bash
systemctl --user show-environment | grep -E 'WAYLAND_DISPLAY|XDG_CURRENT_DESKTOP'
```

#### 4.5.4 Restart after configuration rebuilds:

```Bash
systemctl --user restart waybar-waktusolat.service
```

## 5. Developer Guide

### 5.1 Local Development Environment (`direnv` + Flake)

#### 5.1.1 Navigate to the project directory and allow `direnv`:

```Bash
cd ~/src/waybar-waktusolat
direnv allow
```

#### 5.1.2 Entering the directory automatically loads `devShells.default`, providing:

- `waybar`
- `powerline-fonts` (`Fira Mono for Powerline`)
- `font-awesome`
- `fontconfig` (with `FONTCONFIG_FILE` scoped to the project's font directories)

### 5.2 Testing Changes Live

#### 5.2.1 Verify font resolution:

```Bash
fc-match -f '%{family} | %{style} | %{size}\n' "Fira Mono for Powerline:bold:size=9"
```

#### 5.2.2 Test `waktusolat.sh` output format:

The script must emit single-line JSON compatible with Waybar's `"return-type": "json"` (updated every 1 second):

```Bash
./scripts/waktusolat.sh
```

#### 5.2.3 Run Waybar directly against local working files:

```Bash
WAKTUSOLAT_SCRIPT_DIR="$PWD/scripts" waybar -c ./topbar.jsonc -s ./style.css
```

### 5.3 Editing Guidelines

#### 5.3.1 Git tracking required for Nix evaluation:

Because flakes copy tracked files into the Nix store, always stage newly created files (`git add <file>`) before running `nix build`, `nix run`, or updating your NixOS system flake.

#### 5.3.2 Font styling (`style.css`):

Keep `"Fira Mono for Powerline"` first in `* { font-family: ...; }` with `FontAwesome` as fallback, `font-size: 9pt;`, and `font-weight: bold;` so glyphs and box-drawing/Powerline characters align cleanly across modules.

#### 5.3.3 Script path resolution (`topbar.jsonc`):

`custom/waktusolat` executes `${WAKTUSOLAT_SCRIPT_DIR:-$HOME/.config/waybar/scripts}/waktusolat.sh`. Keep `WAKTUSOLAT_SCRIPT_DIR` exported in the wrapper script inside `flake.nix` so packaged runs always use the Nix store copy of `scripts/`.
