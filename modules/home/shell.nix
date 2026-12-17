# Terminal: kitty + zsh (de kadachi, kasane/zsh, sin el modo vim) + starship
{ config, ... }:
{
  programs = {
    kitty = {
      enable = true;
      settings = {
        enable_audio_bell = "no";
        window_padding_width = 8;
        scrollback_lines = 8000;
        cursor_trail = 3;
        cursor_trail_decay = "0.1 0.4";
        remember_window_size = "no";
      };
    };

    zsh = {
      enable = true;
      dotDir = "${config.xdg.configHome}/zsh";
      history.path = "${config.xdg.dataHome}/zhistory";
      syntaxHighlighting.enable = true;
      initContent = ''
        setopt AUTO_PUSHD SHARE_HISTORY MENUCOMPLETE
        autoload -U history-search-end
        zle -N history-beginning-search-backward-end history-search-end
        zle -N history-beginning-search-forward-end history-search-end
        bindkey "^[OA" history-beginning-search-backward-end
        bindkey "^[OB" history-beginning-search-forward-end
        zstyle ':completion:*' menu select
        zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'

        claude() {
          if [[ -f $HOME/.local/bin/claude-account ]]; then
            python3 $HOME/.local/bin/claude-account "$@"
          else
            command claude "$@"
          fi
        }
      '';
      shellAliases = {
        rbd = "nh os switch";
        ls = "eza --icons=auto";
      };
    };

    starship.enable = true;
  };
}
