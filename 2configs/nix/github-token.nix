{ config, lib, ... }:
# Feed the GitHub token from `gh auth token` into nix.conf so flake inputs and
# tarball fetches from github.com are authenticated and stop tripping the rate
# limit. nix reads the token from `access-tokens = host=token` (see
# libfetchers/fetch-settings.hh); `!include` keeps the secret out of the
# generated nix.conf.
#
# The secret is decrypted by sops-nix at activation, not build, so the
# nix.conf fragment that carries the token is written by an activation script
# (deps = setupSecrets) rather than a build-time derivation.
{
  sops.secrets.github-token = {
    format = "binary";
    # root only: nix.conf is read by the daemon and by root-level nix commands;
    # a normal user's flake fetches run through the daemon anyway.
    owner = "root";
  };

  nix.extraOptions = lib.mkAfter ''
    !include /etc/nix/github-token.conf
  '';

  # nix parses `access-tokens` from a config file; a bare-token secret file
  # would not parse (a token line needs `key = value`). Wrap the decrypted
  # secret in a tiny nix.conf fragment. Written at activation so the secret
  # is already decrypted by sops-nix.
  system.activationScripts.githubTokenConf = {
    deps = [ "setupSecrets" ];
    text = ''
      echo "access-tokens = github.com=$(< ${config.sops.secrets.github-token.path})" \
        > /etc/nix/github-token.conf
      chmod 0644 /etc/nix/github-token.conf
    '';
  };
}
