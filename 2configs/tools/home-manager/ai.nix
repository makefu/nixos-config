{ pkgs, inputs, lib, osConfig ? null, ... }:
let
  aiTools = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  herdrEternal = inputs.herdr-eternal.packages.${pkgs.stdenv.hostPlatform.system};
  micsSkillsPkgs = inputs.mics-skills.packages.${pkgs.stdenv.hostPlatform.system};

  p0BaseUrl = "https://inference.p0.contact/v1";
  p0Model = "Qwen3.8-27B-FP8";
  p0KeyFile =
    if osConfig != null
    then osConfig.sops.secrets.x-p0-inference-api-key.path
    else "/run/secrets/x-p0-inference-api-key";

  # herdr-app's shipped layouts and mods are read-only and clones never get
  # upstream updates, so derive the personal variants from the packaged
  # source instead: a tab bar that labels unnamed tabs with their program
  # (tmux's automatic-rename). The layout using them is vendored in
  # ./herdr-app/layouts/mic92.json.
  herdrAppSrc = aiTools.herdr-app.src;
  # Patches disabled for now (upstream llm-agents packages unpatched):
  #   herdr-core-xtversion.patch  — zsh XTVERSION tmux auto-start skip
  #   herdr-app-block-selection.patch — copy-mode ctrl-v rectangular select
  #   herdr-remote-ssh-command.patch — remote.ssh_command for herdr-eternal-ssh
  # herdrApp = (aiTools.herdr-app.override { herdr-core = herdrCore; }).overrideAttrs …
  herdrTabs = pkgs.runCommand "herdr-app-tabs-auto" { } ''
    cp -r ${herdrAppSrc}/defaults/mods/tabs $out
    chmod -R u+w $out
    substituteInPlace $out/main.js --replace-fail \
      'const name = label(c, lead);' \
      'const name = c.named ? label(c, lead) : `''${c.index} ''${label(c, lead)}`;'
  '';
  # The agents list without program icons: every row is pi anyway.
  # herdr-app keeps per-machine state (zoom, layout options) in its settings,
  # so the live file is a merge instead of a symlink into this repo.
  herdrAppSettings = pkgs.writeShellScript "herdr-app-settings" ''
    live=''${XDG_CONFIG_HOME:-$HOME/.config}/herdr-app/settings.json
    if [ -e "$live" ]; then
      ${lib.getExe pkgs.jq} -s '.[0] * .[1]' "$live" ${./herdr-app-settings.json} > "$live.new"
      mv "$live.new" "$live"
    else
      # -L: a dangling symlink into the repo would be written through
      [ ! -L "$live" ] || rm "$live"
      install -Dm644 ${./herdr-app-settings.json} "$live"
    fi
  '';
  herdrAgents = pkgs.runCommand "herdr-app-agents-plain" { } ''
    cp -r ${herdrAppSrc}/defaults/mods/agents $out
    chmod -R u+w $out
    substituteInPlace $out/main.js --replace-fail \
      'if (!p?.icon) return null;' 'return null;'
  '';
in
{

    imports = [
      inputs.mics-skills.homeModules.default
      ./omp.nix
      ./herdr-app.nix
    ];

    # Default prompt: mirror the Claude Code CLAUDE.md ruleset into pi and
    # opencode via each tool's official global-instructions file, so all
    # three agents share one prompt. Neither tool writes these files, so
    # store symlinks are safe.
    # - pi: ~/.pi/agent/AGENTS.md is the global context file; SYSTEM.md /
    #   APPEND_SYSTEM.md would replace/append the system prompt itself.
    #   Keep AGENTS.md so pi's own default prompt stays intact.
    # - opencode: ~/.config/opencode/AGENTS.md is auto-loaded for every
    #   session (global rules). The alternative knobs — `instructions` in
    #   opencode.json (extra files) and agent.build.prompt (full replace) —
    #   are deliberately unused to avoid double-loading the ruleset.
    home.file.".pi/agent/AGENTS.md".source = ./.claude/CLAUDE.md;
    home.file.".config/opencode/AGENTS.md".source = ./.claude/CLAUDE.md;

    #home.file.".config/workmux/config.yaml".source = ./.config/workmux/config.yaml;

    # pi reads ~/.pi/agent/models.json and never writes it, so a nix store
    # symlink is safe here (settings.json below is not — pi rewrites it).
    home.file.".pi/agent/models.json".text = builtins.toJSON {
      providers.p0 = {
        baseUrl = p0BaseUrl;
        api = "openai-completions";
        apiKey = "!cat ${p0KeyFile}";
        models = [{
          id = p0Model;
          contextWindow = 262144;
          name = "Qwen 3.8 (27B, p0)";
          reasoning = true;
          # vLLM's /v1/models advertises no modality; declare image input by
          # hand or pi refuses to attach images.
          input = [ "text" "image" ];
          compat = {
            supportsDeveloperRole = false;
            thinkingFormat = "qwen-chat-template";
            reasoningEffortMap = {
              "minimal" = "low";
              "medium" = "medium";
              "xhigh"   = "high";
            };
          };
        }];
      };
      providers.jack = {
        # vLLM serves on :8000; the bare host (port 80) has nothing bound.
        baseUrl = "http://jack.r:8000/v1";
        api = "openai-completions";
        apiKey = "dummy";
        models = [{
          id = "qwen";
          # contextWindow = 262144;
          name = "Qwen";
          reasoning = true;
          input = [ "text" "image" ];
          compat = {
            supportsDeveloperRole = false;
            thinkingFormat = "qwen-chat-template";
            reasoningEffortMap = {
              "minimal" = "low";
              "medium" = "medium";
              "xhigh"   = "high";
            };
          };
        }];
      };
    };

    programs.mics-skills = {
      enable = true;
      package = micsSkillsPkgs;
      skillDirs = [
        ".claude/skills"
        ".opencode/skills"
        ".pi/agent/skills"
        ".omp/agent/skills"
      ];
      skills = [
        #"browser-cli"
        #"calendar-cli"
        #"context7-cli"
        #"db-cli"
        #"gmaps-cli"
        "kagi-search"
        #"n8n-cli"
        "pexpect-cli"
        "screenshot-cli"
        "queue"
      ];
    };
    home.packages = [
      aiTools.pi
      aiTools.orca
      aiTools.herdr-app
      aiTools.herdr-core
      aiTools.herdr
      herdrEternal.herdr-eternal
      pkgs.zoxide   # sesh mod: `zoxide query --list`
      pkgs.ha-mcp
    ];

    # Stub that points agents at `hc --skill` / `herdr-app --skill`, which
    # always match the installed versions.
    # Copied out so the 90MB source tree stays out of the profile closure.
    home.file.".claude/skills/herdr-core".source = pkgs.runCommand "herdr-core-skill" { } ''
      cp -r ${aiTools.herdr-core.src}/skills/herdr-core $out
    '';

    home.activation.herdrAppSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run ${herdrAppSettings}
    '';

    # recursive: the app writes jsconfig.json and .d.ts files next to each mod.
    xdg.configFile."herdr-app/mods/tabs-auto" = {
      source = herdrTabs;
      recursive = true;
    };
    xdg.configFile."herdr-app/mods/agents-plain" = {
      source = herdrAgents;
      recursive = true;
    };

    # herdr --remote transport: herdr-eternal-ssh resolves targets from
    # ~/.config/herdr-eternal/config.toml. The remote.ssh_command key only
    # exists on the patched herdr (herdr-remote-ssh-command.patch); plain
    # upstream herdr uses ssh, so the transport is dormant until the patch
    # is re-enabled.
    xdg.configFile."herdr/config.toml".text = ''
      [remote]
      ssh_command = "herdr-eternal-ssh"
      manage_ssh_config = false
    '';

    # Targets: omo and gum each run a herdr-eternal-server (see
    # 2configs/tools/herdr-eternal.nix).
    # Token: same value as the clan secret herdr-eternal-token on gum +
    # omo (server side reads it via tokenFile); the client has no
    # tokenFile option, so the literal is inlined here — store-visible,
    # accepted for a single-user mesh token. Keep in sync with the
    # secret.
    xdg.configFile."herdr-eternal/config.toml".text = ''
      [targets.omo]
      url = "ws://omo.i:7433/herdr-eternal"
      token = "b532b55dc9b76093f5efc904bd17d60e6918446ce8b99045ce241523cf67acd5"

      [targets.gum]
      url = "ws://gum.i:7433/herdr-eternal"
      token = "b532b55dc9b76093f5efc904bd17d60e6918446ce8b99045ce241523cf67acd5"
    '';
}
