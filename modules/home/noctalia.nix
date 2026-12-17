# De kadachi (kasane/desktop/noctalia): barra arriba, notificaciones, lanzador y menú de apagado
{
  config,
  osConfig,
  pkgs,
  ...
}:
let
  ipc = "noctalia msg";
in
{
  programs.noctalia = {
    enable = true;
    settings = {
      # Bloquea hyprlock (hypridle, ver hyprland.nix); si no, Noctalia se adelanta con su pantalla gris
      lockscreen.enabled = false;

      # Del catálogo community: Tailscale (equipos de la tailnet) y uso de Claude (límites de 5 h y semanal).
      # Esto solo los marca: la primera vez hay que descargarlos con `noctalia msg plugins enable <id>`.
      # claudecode lee ~/.claude/.credentials.json y renueva el token si caduca
      plugins.enabled = [
        "rylos/tailnet"
        "jrohland/claudecode"
        # Fork de raycursive/github-prs en ~/Projects/noctalia-plugins (github.com/Sn4pe/noctalia-plugins).
        # Fuente: `noctalia msg plugins source add sn4pe path ~/Projects/noctalia-plugins`
        "sn4pe/octobar" # usa la sesión de `gh`; no guarda tokens
        "sn4pe/workbench" # local, ver workbench.nix
        "sn4pe/lyrics"
      ];
      # PRs que te asignan, que esperan tu revisión, los tuyos y donde te mencionan, sin los proyectos personales
      plugin_settings."sn4pe/octobar" = {
        rules = [
          "assignee:@me"
          "review-requested:@me"
          "author:@me"
          "mentions:@me"
        ];
        # Publica como usuario, no como bot
        ignored_authors = [ "agentos-bot" ];
        clickable_notifications = true;
        tracked_branches."~/Projects/agentos" = "develop";
        # Comodines con *: con "/" casa con owner/repo, sin "/" solo con el nombre del repo
        excluded_repositories = [
          "bladetiers/*"
          "*/shirabe*"
          "tulipjs/*"
        ];
      };

      bar.default = {
        enabled = true;
        position = "top";
        background_opacity = osConfig.stylix.opacity.terminal;
        margin_edge = 8;
        margin_ends = 8;
        start = [ "group:nav" ];
        # Trabajo en el centro: uso de Claude, PRs, develop, Jira y Docker (estos tres se ocultan si no hay nada)
        center = [ "group:dev" ];
        widget_spacing = 10;
        # A la derecha, cada bloque en su cápsula para que no quede todo pegado
        end = [
          "group:sys"
          "group:svc"
          "group:ctl"
          "group:time"
        ];
        capsule_group =
          map
            (g: {
              inherit (g) id members;
              padding = 8.0;
              widget_spacing = 8;
            })
            [
              # Lanzador y escritorios en su cápsula, como los bloques de la derecha
              {
                id = "nav";
                members = [
                  "launcher"
                  "workspaces"
                ];
              }
              {
                id = "desks";
                members = [ "workspaces" ];
              }
              {
                id = "sys";
                members = [
                  "cpu"
                  "gpu"
                  "ram"
                ];
              }
              {
                id = "dev";
                members = [
                  "jrohland/claudecode:pill"
                  "sn4pe/octobar:bar"
                  "sn4pe/workbench:jira"
                  "sn4pe/workbench:docker"
                ];
              }
              {
                id = "svc";
                members = [ "rylos/tailnet:bar" ];
              }
              {
                id = "ctl";
                members = [
                  "caffeine"
                  "notifications"
                  "tray"
                  "bluetooth"
                  "volume"
                ];
              }
              {
                id = "time";
                members = [
                  "date"
                  "clock"
                ];
              }
              # Solo la usa el monitor derecho
              {
                id = "music";
                members = [ "sn4pe/lyrics:lyrics" ];
              }
            ];
        # Monitor derecho (Slack, Spotify, docs): sin estadísticas ni bandeja, que ya están a la izquierda.
        # match por número de serie, como en hyprland.nix
        monitor.secundario = {
          match = "PB4H603502614";
          start = [ "group:desks" ];
          center = [ "group:music" ];
          end = [ ];
        };
      };

      theme.builtin = "Catppuccin";

      # Lo que pide acción en octobar (revisión, cambios pedidos, CI roto) suena y se queda
      # hasta cerrarlo, el resto sin sonido. Gana el primer filtro que casa
      notification = {
        layer = "overlay";
        filter = {
          octobar_alert = {
            match = "octobar.alert"; # categoría que pone octobar, no el nombre de la app
            override_duration = 0;
            play_sound = true;
          };
          quiet = {
            match_content = ".";
            play_sound = false;
          };
        };
        filter_order = [
          "octobar_alert"
          "quiet"
        ];
      };
      # El interruptor general también enciende los demás sonidos
      audio = {
        enable_sounds = true;
        enable_notification_sounds = true;
        enable_volume_sounds = false;
        enable_power_sounds = false;
        enable_screenshot_sounds = false;
        sound_volume = 1.0; # a 0.5 no se oye con música
        # Solo suenan las alertas de octobar: el tema cambia su sonido por bell, ver abajo
        sound_theme = "alerts";
      };

      osd = {
        enabled = true;
        position = "bottom_center";
      };

      shell = {
        polkit_agent = true;
        panel.transparency_mode = "glass";
        # Menú de Ctrl+Alt+Supr: apagar, reiniciar, bloquear. Sin suspender (ver system/desktop.nix)
        session = {
          grid = true;
          grid_columns = 2;
          actions = [
            {
              action = "shutdown";
              countdown_seconds = 10.0;
              enabled = true;
              shortcut = "1";
              variant = "destructive";
            }
            {
              action = "reboot";
              countdown_seconds = 10.0;
              enabled = true;
              shortcut = "2";
              variant = "default";
            }
            {
              action = "lock";
              countdown_seconds = 0.0;
              enabled = true;
              shortcut = "3";
              variant = "default";
            }
          ];
        };
      };

      wallpaper.enabled = false; # el fondo lo pone awww

      widget = {
        clock.format = "{:%H:%M}";
        "jrohland/claudecode:pill" = {
          pill_metric = "both";
          pill_extras = "countdown";
        };
        media.max_length = 160.0;
        "sn4pe/octobar:bar".hide_when_zero = true;
        gpu = {
          type = "sysmon";
          stat = "gpu_usage";
        };
        tray.drawer = true; # iconos de la bandeja agrupados en un desplegable
        # Números en gris (más claro si está vacío) y el activo en una pastilla del color del texto
        # con el número en contraste; sin iconos de apps ni el azul y morado de serie.
        # En hex de Stylix y no como rol: con un rol oscuro Noctalia pinta el número del mismo color
        workspaces = {
          style = "regular";
          show_icons = false;
          focused_color = "#${config.lib.stylix.colors.base05}";
          occupied_color = "surface_container_highest";
          empty_color = "surface_container";
        };
      };
    };
  };

  # Tema de sonido de audio.sound_theme: freedesktop con bell como sonido de notificación,
  # que message-new-instant no se oye con música
  xdg.dataFile = {
    "sounds/alerts/index.theme".text = ''
      [Sound Theme]
      Name=alerts
      Inherits=freedesktop
      Directories=stereo

      [stereo]
      OutputProfile=stereo
    '';
    "sounds/alerts/stereo/message-new-instant.oga".source =
      "${pkgs.sound-theme-freedesktop}/share/sounds/freedesktop/stereo/bell.oga";
  };

  wayland.windowManager.hyprland.extraLuaFiles.noctalia = ''
    hl.on("hyprland.start", function()
      hl.exec_cmd("uwsm app -- noctalia")
    end)

    hl.bind("SUPER + D", hl.dsp.exec_cmd("${ipc} panel-toggle launcher"))
    hl.bind("SUPER + Space", hl.dsp.exec_cmd("${ipc} panel-toggle launcher"))
    -- F4 del Keychron (dibujo de Launchpad), remapeada en su capa Win a "WWW Search"
    hl.bind("XF86Search", hl.dsp.exec_cmd("${ipc} panel-toggle launcher"))
    hl.bind("CTRL + ALT + Delete", hl.dsp.exec_cmd("${ipc} panel-toggle session"))
    hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("${ipc} brightness-up"), { locked = true, repeating = true })
    hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("${ipc} brightness-down"), { locked = true, repeating = true })
  '';
}
