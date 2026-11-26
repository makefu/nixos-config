# Public aarch64 community builder used for RK3399 / ARM image builds.
{
  nix = {
    distributedBuilds = true;
    buildMachines = [
      {
        hostName = "aarch64-build-box.nix-community.org";
        maxJobs = 16;
        speedFactor = 10;
        sshKey = "/home/makefu/.ssh/id_ed25519_nixos"; # buildbox-authorized key (plain id_ed25519 is not registered)
        sshUser = "makefu";
        system = "aarch64-linux";
        supportedFeatures = [ "big-parallel" ];
      }
    ];
  };
}
