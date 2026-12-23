{ pkgs, inputs, ... }:
let
  aiTools = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  environment.systemPackages = with aiTools; [
    herdr-core
    # the remote `herdr` server binary herdr-eternal-ssh bootstraps
    herdr
  ];
}
