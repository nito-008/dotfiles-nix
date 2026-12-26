{
  inputs,
  config,
  pkgs,
  lib,
  githubUsername,
  githubEmail,
  ...
}:
let
  shell = (import ../modules/config/zsh.nix { inherit pkgs; }).programs.zsh;
  git = (import ../modules/config/git.nix { inherit pkgs githubUsername githubEmail; });
  commands =
    map (package: if package == pkgs.rar then lib.lowPrio package else package)
      (import ../modules/config/commands.nix { inherit pkgs; }).environment.systemPackages;
  languages = (import ../modules/config/languages.nix { inherit pkgs; }).environment.systemPackages;
  fontConfig = (import ../modules/config/fonts.nix { inherit pkgs; }).fonts;
in
{
  imports = [
    ./home.nix
    ../modules/config/starship.nix
  ];

  targets.genericLinux.enable = true;
  xdg.enable = true;
  fonts.fontconfig = {
    enable = true;
    inherit (fontConfig.fontconfig) defaultFonts;
  };

  home.packages =
    commands
    ++ languages
    ++ git.environment.systemPackages
    ++ fontConfig.packages
    ++ (with pkgs; [
      inputs.nixvimConfig.packages.${pkgs.stdenv.hostPlatform.system}.default
      tmux
      uv
      (lib.setPrio 20 clang)
      llvm
      lld
      gdb
      cmake
      ninja
      pkg-config
      autoconf
      automake
      libtool
      m4
      nasm
      yasm
      ccache
      sccache
      mercurial
    ]);

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
    BROWSER_WORKSPACE = "/work";
    CCACHE_DIR = "/work/cache/ccache";
    SCCACHE_DIR = "/work/cache/sccache";
    NPM_CONFIG_PREFIX = "$HOME/.local";
  };
  home.sessionPath = [
    "$HOME/.local/bin"
    "/nix/var/nix/profiles/default/bin"
  ];

  home.file.".xsession" = {
    executable = true;
    text = ''
      #!/bin/sh
      . /etc/profile.d/nix.sh
      . "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh"
      export XDG_DATA_DIRS="$HOME/.nix-profile/share:''${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
      unset SESSION_MANAGER DBUS_SESSION_BUS_ADDRESS
      export XDG_SESSION_TYPE=x11
      export XDG_CURRENT_DESKTOP=KDE
      export DESKTOP_SESSION=plasma
      export QT_QPA_PLATFORM=xcb
      exec /usr/bin/dbus-run-session -- /usr/bin/startplasma-x11
    '';
  };

  xdg.desktopEntries = {
    herdr = {
      name = "Herdr";
      exec = "/usr/bin/konsole --workdir /work -e ${pkgs.zsh}/bin/zsh -l -c herdr";
      icon = "utilities-terminal";
      categories = [ "Development" ];
    };
    neovim = {
      name = "Neovim";
      exec = "/usr/bin/konsole --workdir /work -e ${pkgs.zsh}/bin/zsh -l -c nvim";
      icon = "accessories-text-editor";
      categories = [
        "Development"
        "TextEditor"
      ];
    };
  };

  # Replaces the hook that modules/config/zsh.nix used to put in shellInit.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.git = {
    enable = true;
    settings = git.programs.git.config;
  };

  programs.zsh = {
    dotDir = config.home.homeDirectory;
    enableCompletion = shell.enableCompletion;
    autosuggestion.enable = shell.autosuggestions.enable;
    syntaxHighlighting = shell.syntaxHighlighting;
    oh-my-zsh = shell.ohMyZsh;
    initContent =
      shell.shellInit
      + shell.interactiveShellInit
      + ''
        # RDP provides the display; the NixOS host's separate Xpra display is absent.
        servo() {
          ./mach build || return
          ./mach run "$@"
        }
      '';
    shellAliases =
      (builtins.removeAttrs shell.shellAliases [
        "hm"
        "nixos"
      ])
      // {
        hm = "home-manager switch --flake $HOME/src/github.com/nito-008/dotfiles-nix#browser-playground";
      };
  };

  home.activation.plasmaBrowserDefaults = lib.hm.dag.entryAfter [ "plasmaPreferences" ] ''
    run /usr/bin/kwriteconfig5 --file kdeglobals --group General --key BrowserApplication google-chrome.desktop
    run env XDG_CURRENT_DESKTOP=KDE KDE_SESSION_VERSION=5 /usr/bin/xdg-settings set default-web-browser google-chrome.desktop
    for mime in text/html application/xhtml+xml x-scheme-handler/http x-scheme-handler/https; do
      run env XDG_CURRENT_DESKTOP=KDE KDE_SESSION_VERSION=5 /usr/bin/xdg-mime default google-chrome.desktop "$mime"
    done
  '';

  home.activation.plasmaPerformance = lib.hm.dag.entryAfter [ "plasmaPreferences" ] ''
    run /usr/bin/kwriteconfig5 --file kdeglobals --group KDE --key AnimationDurationFactor 0
    run /usr/bin/kwriteconfig5 --file kdeglobals --group KDE --key GraphicEffectsLevel 0
    run /usr/bin/kwriteconfig5 --file kwinrc --group Compositing --key Enabled false
    for effect in blur contrast slidingpopups fade fadedesktop glide minimizeanimation squash maximize scale sheet wobblywindows magiclamp; do
      run /usr/bin/kwriteconfig5 --file kwinrc --group Plugins --key "''${effect}Enabled" false
    done
    run /usr/bin/kwriteconfig5 --file breezerc --group Windeco --key ShadowSize 0
  '';

  # Immutable config symlinks prevent KDE's settings dialogs from saving changes.
  home.activation.plasmaPreferences = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    for key in font menuFont smallestReadableFont toolBarFont; do
      run /usr/bin/kwriteconfig5 --file kdeglobals --group General --key "$key" "Noto Sans,-1,16,5,50,0,0,0,0,0"
    done
    run /usr/bin/kwriteconfig5 --file kdeglobals --group General --key fixed "JetBrainsMono Nerd Font,-1,18,5,50,0,0,0,0,0"
    run /usr/bin/kwriteconfig5 --file kdeglobals --group WM --key activeFont "Noto Sans,-1,16,5,75,0,0,0,0,0"
    run /usr/bin/kwriteconfig5 --file kdeglobals --group KDE --key widgetStyle Breeze
    run /usr/bin/kwriteconfig5 --file kdeglobals --group Icons --key Theme breeze
    run /usr/bin/kwriteconfig5 --file kcmfonts --group General --key forceFontDPI 96
    run /usr/bin/kwriteconfig5 --file konsolerc --group "Desktop Entry" --key DefaultProfile Browser.profile
    run mkdir -p "$HOME/.local/share/konsole" "$HOME/.config/gtk-3.0"
    profile="$HOME/.local/share/konsole/Browser.profile"
    run /usr/bin/kwriteconfig5 --file "$profile" --group General --key Name Browser
    run /usr/bin/kwriteconfig5 --file "$profile" --group General --key Parent FALLBACK/
    run /usr/bin/kwriteconfig5 --file "$profile" --group General --key Command "${pkgs.zsh}/bin/zsh"
    run /usr/bin/kwriteconfig5 --file "$profile" --group General --key Directory /work
    run /usr/bin/kwriteconfig5 --file "$profile" --group Appearance --key Font "JetBrainsMono Nerd Font,-1,18,5,50,0,0,0,0,0"
    run /usr/bin/kwriteconfig5 --file "$HOME/.config/gtk-3.0/settings.ini" --group Settings --key gtk-font-name "Noto Sans 16px"
    run /usr/bin/kwriteconfig5 --file "$HOME/.config/gtk-3.0/settings.ini" --group Settings --key gtk-theme-name Breeze
    run /usr/bin/kwriteconfig5 --file "$HOME/.config/gtk-3.0/settings.ini" --group Settings --key gtk-icon-theme-name breeze
    run /usr/bin/kwriteconfig5 --file "$HOME/.config/gtk-3.0/settings.ini" --group Settings --key gtk-xft-dpi 98304
  '';
}
