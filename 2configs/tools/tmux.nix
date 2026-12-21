{ ... }:
let
  mainUser = "makefu";
in
{
  home-manager.users.${mainUser} = {
    programs.tmux = {
      enable = true;
      # Home-manager defaults (mouse off, emacs keys) would fight the
      # workflow: the mouse selection is the primary copy mechanism.
      mouse = true;
      keyMode = "vi";
      # set-clipboard defaults to "external" in tmux 3.4+: only the client
      # may set the terminal clipboard, applications (tmux copy-mode, vim)
      # may not. "on" lets copy-mode push its selection to the terminal
      # clipboard via OSC 52, which is what bridges the remote tmux copy to
      # the local ghostty/Wayland clipboard.
      extraConfig = ''
        set -g set-clipboard on
        # Mouse selection: release of button 1 copies the selection and
        # exits copy mode (tmux 3.2+ default; kept explicit so the behaviour
        # does not depend on the tmux version a host happens to ship).
        bind -T copy-mode-vi MouseDragEnd1Pane send -X copy-selection-and-cancel
        bind -T copy-mode    MouseDragEnd1Pane send -X copy-selection-and-cancel
      '';
    };
  };
}