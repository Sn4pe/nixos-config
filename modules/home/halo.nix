# halo (~/Projects/halo): menú radial que se abre en el cursor, para acciones sin atajo propio.
# Se abre con SUPER + X, SUPER + botón central o dos toques de SUPER. Letra o clic elige,
# BackSpace o el centro vuelve, Escape o un clic fuera cierra
{
  config,
  inputs,
  osConfig,
  pkgs,
  ...
}:
let
  halo = inputs.halo.packages.${pkgs.stdenv.hostPlatform.system}.default;
  colors = config.lib.stylix.colors;

  # `exec` va por /bin/sh cuando el menú ya se ha cerrado
  terminal = args: "uwsm app -- kitty ${args}";
  wallpaperMode = key: mode: {
    inherit key;
    label = "Fondos: ${mode}";
    icon = "preferences-desktop-wallpaper-symbolic";
    exec = "wallpaper-mode ${mode}";
  };

  # Lo que no tiene atajo propio. Iconos del tema (kora), por nombre freedesktop
  menu = {
    label = "Menú";
    items = [
      {
        key = "x";
        label = "AWS local";
        icon = "network-server-symbolic";
        items = [
          {
            key = "u";
            label = "Levantar";
            icon = "media-playback-start-symbolic";
            exec = "aws-emu up";
          }
          {
            key = "s";
            label = "Parar";
            icon = "media-playback-stop-symbolic";
            exec = "aws-emu down";
          }
          {
            key = "t";
            label = "Terminal";
            icon = "utilities-terminal-symbolic";
            exec = terminal "aws-emu shell";
          }
        ];
      }
      {
        key = "a";
        label = "Aspecto";
        icon = "applications-graphics-symbolic";
        items = [
          {
            key = "t";
            label = "Tema claro u oscuro";
            icon = "weather-clear-symbolic";
            exec = "theme";
          }
          {
            key = "f";
            label = "Otro fondo";
            icon = "view-refresh-symbolic";
            exec = "systemctl --user start wallpaper-rotate";
          }
          (wallpaperMode "a" "ascii")
          (wallpaperMode "m" "monet")
          (wallpaperMode "s" "sorolla")
          (wallpaperMode "d" "todos")
        ];
      }
      {
        key = "s";
        label = "Sistema";
        icon = "emblem-system-symbolic";
        items = [
          {
            key = "n";
            label = "No molestar";
            icon = "notifications-disabled-symbolic";
            exec = "noctalia msg notification-dnd-toggle";
          }
          {
            key = "m";
            label = "Micrófono";
            icon = "microphone-sensitivity-muted-symbolic";
            exec = "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
          }
          {
            key = "l";
            label = "Bloquear";
            icon = "system-lock-screen-symbolic";
            exec = "loginctl lock-session";
          }
          {
            key = "z";
            label = "Suspender";
            icon = "weather-clear-night-symbolic";
            exec = "systemctl suspend";
          }
          {
            key = "e";
            label = "Cerrar sesión";
            icon = "system-log-out-symbolic";
            exec = "uwsm stop";
          }
        ];
      }
      {
        key = "e";
        label = "Estudiar";
        icon = "accessories-dictionary-symbolic";
        exec = "sh ~/.local/bin/study";
      }
    ];
  };
in
{
  home.packages = [ halo ];

  xdg.configFile."halo/config.json".text = builtins.toJSON {
    inherit menu;
    double_tap_ms = 350;
    theme = {
      background = "#${colors.base00}ee";
      foreground = "#${colors.base05}";
      accent = "#${colors.base0D}";
      muted = "#${colors.base03}";
      font_family = osConfig.stylix.fonts.sansSerif.name;
      font_size = 11;
    };
  };

  # Residente para que el menú abra al instante: `halo toggle` solo avisa a este proceso
  systemd.user.services.halo = {
    Unit = {
      Description = "Menú radial halo";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${halo}/bin/halo";
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # Cada toque suelto de SUPER avisa a halo, que cuenta el doble
  wayland.windowManager.hyprland.extraLuaFiles.halo = ''
    hl.bind("SUPER + X", hl.dsp.exec_cmd("halo toggle"))
    hl.bind("SUPER + mouse:274", hl.dsp.exec_cmd("halo toggle"))
    hl.bind("SUPER + Super_L", hl.dsp.exec_cmd("halo tap"), { release = true })
  '';
}
