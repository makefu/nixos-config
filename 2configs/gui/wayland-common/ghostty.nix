{ ... }:
let
  mainUser = "makefu";
in {
  # Terminal
  home-manager.users.${mainUser} = {
    programs.ghostty = {
      enable = true;
      settings = {
        # --- font ---
        font-family = "Terminus";
        font-size = 12;

        # --- clipboard: tmux-over-ssh bridge ---
        # tmux copy-mode emits OSC 52 so the selection reaches the local
        # ghostty/Wayland clipboard and can be pasted into the browser.
        # ghostty honours OSC 52 writes; clipboard-read = ask matches the
        # previous kitty behaviour (prompt before a program may read the
        # clipboard).
        clipboard-read = "ask";
        clipboard-write = "allow";

        # --- window chrome: keep it clean ---
        # Tiling WM owns geometry; never restore cached state (kitty had the
        # same problem: a closed maximized window made every new terminal
        # open fullscreen).
        window-save-state = "never";
        # No window border, no GTK titlebar, no tab ribbon at the top.
        window-decoration = false;
        gtk-titlebar = false;
        gtk-tabs-location = "hidden";

        # --- behaviour (ported from kitty config) ---
        copy-on-select = "primary";
        confirm-close-surface = false;
        quit-after-last-window-closed = true;
        scrollback-limit-lines = 1000000;
        bell-features = "no-system,no-audio,attention,title,no-border";

        # --- keybindings (ported from kitty config) ---
        keybind = [
          "shift+insert=paste_from_clipboard"
          "ctrl+shift+insert=paste_from_selection"
          "ctrl+shift+r=clear_screen"
        ];
      };
    };
  };
}