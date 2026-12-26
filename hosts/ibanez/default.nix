# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{
  config,
  pkgs,
  username,
  ...
}:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ../../modules/config/corosync.nix # Corosync qnetd quorum service for Proxmox
  ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Clear /tmp on every boot for a clean state
  boot.tmp.cleanOnBoot = true;

  # Compatibility for scripts with hardcoded /bin/bash shebangs.
  systemd.tmpfiles.rules = [
    "L+ /bin/bash - - - - /run/current-system/sw/bin/bash"
  ];

  # Swap: compressed RAM first, the SSD partition only as overflow.
  # The SSD is slow under write load, so pages that were swapped to it made
  # interactive programs stall on every swap-in long after memory was free again.
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50; # up to 8 GB of pages, held compressed in RAM
    priority = 100; # used before the disk partition (priority -1)
  };
  boot.kernel.sysctl = {
    "vm.swappiness" = 100; # zram swap-in is cheap; prefer it to dropping file cache
    "vm.page-cluster" = 0; # no read-ahead on swap-in: zram has no seek cost
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125; # start reclaim a little earlier, in the background
  };

  # Writeback: flush early and in small pieces. The defaults (10% / 20% of RAM)
  # let gigabytes of dirty pages pile up and then hit the slow SSD in one burst,
  # which stalls every other program (and once timed out a write).
  boot.kernel.sysctl."vm.dirty_background_bytes" = 64 * 1024 * 1024;
  boot.kernel.sysctl."vm.dirty_bytes" = 256 * 1024 * 1024;

  # I/O scheduler: BFQ keeps interactive reads responsive while builds, rsync
  # and commits write in the background.
  boot.kernelModules = [ "bfq" ];
  services.udev.extraRules = ''
    ACTION=="add|change", KERNEL=="sd[a-z]", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="bfq"
  '';
  fileSystems."/".options = [ "noatime" ]; # no metadata write for every read

  # TRIM every day instead of weekly: this SSD stalls on small writes when it has
  # not been told about freed blocks (flushes took ~400 ms, under 1 ms after a trim).
  services.fstrim.interval = "daily";

  # Nix builds and garbage collection run at idle CPU and I/O priority.
  nix.daemonCPUSchedPolicy = "idle";
  nix.daemonIOSchedClass = "idle";
  # Free store space by itself before the disk fills up (it was at 97%).
  # Deduplicate the store once a week at night instead of on every store write:
  # auto-optimise-store hashed and hard-linked each file as it was added, which
  # doubled the disk work of every copy into the store on this slow SSD.
  nix.optimise = {
    automatic = true;
    dates = [ "Sun 04:30" ];
  };
  # A build from source that starts by mistake must not take every core and the disk.
  nix.settings.max-jobs = 1;
  nix.settings.cores = 2; # of 4
  nix.settings.min-free = 10 * 1024 * 1024 * 1024;
  nix.settings.max-free = 30 * 1024 * 1024 * 1024;

  services.journald.settings.Journal.SystemMaxUse = "500M"; # the journal had grown to 3.9 GB
  powerManagement.cpuFreqGovernor = "performance"; # a desktop server on mains power

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };

  networking.hostName = "ibanez"; # Define your hostname.

  # Enable networking
  networking.networkmanager.enable = true;
  networking.resolvconf.extraConfig = "name_servers=1.1.1.1";
  networking.firewall.enable = true;

  console = {
    keyMap = "jp106";
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  # Shared user settings (shell, wheel/docker groups) are in hosts/common.nix.
  users.defaultUserShell = "/run/current-system/sw/bin/zsh";
  users.users.${username} = {
    description = username;
    extraGroups = [ "networkmanager" ];
  };

  # Enable hardware accelerated graphics drivers for Servo: https://servo.org
  hardware.graphics.enable = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    #  vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    #  wget
    # bug-research: the filing tool signs in to a venue by itself. bws reads the credentials from Bitwarden
    # Secrets Manager (machine account, one project, read only); chromium runs its own profile for that.
    bws
    chromium
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    # Key login only: password and keyboard-interactive login are off (keys in ~/.ssh/authorized_keys).
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?

}
