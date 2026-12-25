{
  inputs,
  pkgs,
  lib,
  enableTailscale,
  ...
}:
{
  imports = [
    ./config/commands.nix # General CLI utilities and system tools
    ./config/cosense.nix # Cosense (Scrapbox) CLI
    ./config/fonts.nix # Font packages and fontconfig defaults
    ./config/git.nix # Git, GitHub CLI, and repository management tools
    ./config/i18n.nix # Locale, fcitx5 input method, and SKK dictionaries
    ./config/docker.nix # Docker runtime and CLI tools (docker-compose, lazydocker)
    ./config/languages.nix # Programming language compilers and runtimes
    ./config/nix-ld.nix # Dynamic linker compatibility for pre-built binaries
    ./config/xpra.nix # Persistent virtual X11 display for GUI development
    ./config/starship.nix # Starship cross-shell prompt
    ./config/zsh.nix # Zsh shell with Oh My Zsh, aliases, and custom functions
  ]
  # Optional service modules — toggled via booleans in flake.nix.
  # When false, the module is not imported at all (no packages, no firewall rules).
  ++ lib.optionals enableTailscale [ ./config/tailscale.nix ];
  environment.systemPackages = with pkgs; [
    # TLS/SSL toolkit and certificate management
    openssl

    # Claude Code, Codex, and Herdr stay outside Nix because their updaters
    # cannot modify /nix/store.
    bubblewrap

    # Build automation
    gnumake

    # Cloudflare Tunnel client
    cloudflared

    # AppImage launcher - run AppImage binaries without extraction
    appimage-run

    # Text editors
    inputs.nixvimConfig.packages.${pkgs.stdenv.hostPlatform.system}.default # Custom NixVim configuration
    nano # Minimal terminal editor

    # Typst - modern typesetting system (alternative to LaTeX)
    typst

    # Network and media CLIs
    httpie # User-friendly HTTP client for the terminal
    yt-dlp # Video/audio downloader for supported media sites

    distrobox # Run any Linux distro inside a container

    # direnv integration - auto-load .envrc when entering a directory
    nix-direnv # Nix-specific direnv extension with faster evaluations
    direnv # Shell environment loader

    # virtual x11 display
    xpra
  ];
}
