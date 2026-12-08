{ lib, pkgs, ... }:
{
  imports = [
    ./shared.nix
    ../hosts/tower/hardware-configuration.nix
    ../modules/embedded.nix
  ];

  networking.hostName = "tower";
  specialisation = lib.mkForce { };
  boot.loader.systemd-boot.configurationLimit = 10;
  swapDevices = [ { device = "/var/lib/swapfile"; size = 16384; } ];

  # Keep the first rebuild responsive on the dual-core desktop.
  nix.settings = { max-jobs = 1; cores = 2; };
  # Keep rsync available for the staged repository migration.
  environment.systemPackages = [ pkgs.rsync ];
}
