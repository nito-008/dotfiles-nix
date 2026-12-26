# Settings shared by every host (ibanez, WSL).
# Host-specific settings live in hosts/<host>/default.nix.
{ pkgs, username, ... }:
{
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  # Set your time zone.
  time.timeZone = "Asia/Tokyo";

  users.users.${username} = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "docker"
    ];
    shell = pkgs.zsh;
  };
}
