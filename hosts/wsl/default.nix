# NixOS-WSL host. Shared settings are in hosts/common.nix.
{ pkgs, username, ... }:
{
  wsl.enable = true;
  wsl.defaultUser = username;

  # USB devices forwarded from Windows with usbipd-win
  # (Windows: `usbipd bind --busid <id>` then `usbipd attach --wsl --busid <id>`).
  wsl.usbip.enable = true;
  # BUSID is the Windows-side physical port: plug the Pixel into the same port.
  wsl.usbip.autoAttach = [ "2-2" "2-4" ];
  # The NixOS-WSL usbip module does not load vhci_hcd; without it, attach fails.
  # boot.kernelModules is ignored here (NixOS-WSL sets boot.kernel.enable = false).
  environment.etc."modules-load.d/vhci-hcd.conf".text = "vhci-hcd\n";

  # Android (adb / fastboot). android-udev-rules was replaced by systemd's
  # uaccess rules, but WSL sessions have no seat, so uaccess never grants
  # access; give the adbusers group the devices instead.
  environment.systemPackages = [
    pkgs.android-tools
    pkgs.usbutils
  ];
  users.groups.adbusers = { };
  users.users.${username}.extraGroups = [ "adbusers" ];
  services.udev.extraRules = ''
    SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ENV{ID_USB_INTERFACES}=="*:ff420?:*", MODE="0660", GROUP="adbusers"
    # Give the WSL user serial access to this Pico W on reconnect.
    SUBSYSTEM=="tty", KERNEL=="ttyACM*", ATTRS{idVendor}=="2e8a", ATTRS{serial}=="E663682593398C32", RUN+="${pkgs.acl.bin}/bin/setfacl -m u:${username}:rw $devnode"
  '';
  networking.hostName = "nixos";
  system.stateVersion = "26.05";

  # Keep builds light on the WSL VM.
  nix.settings.max-jobs = 1;
  nix.settings.cores = 2;
  nix.settings.max-substitution-jobs = 2;

  systemd.services."user@".serviceConfig = {
    Restart = "on-failure";
    RestartSec = "2s";
  };
}
