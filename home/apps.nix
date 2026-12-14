{
  pkgs,
  ...
}:
{
  imports = [
  ];
  # User-level packages managed by home-manager
  home.packages = with pkgs; [
  ];

  # Generate ~/.zshrc so zsh-newuser-install doesn't run on every shell.
  # The actual zsh config (oh-my-zsh, aliases, etc.) lives in modules/config/zsh.nix (/etc/zshrc).
  programs.zsh.enable = true;

  # Keep Codex on npm so upgrades don't have to wait for a nixpkgs update.
  # npm replaces the CLI on disk, but the shared app-server keeps running the
  # old executable and can hide models that require a newer server.
  programs.zsh.initContent = ''
    source ${./codex-update}/codex-update.zsh
  '';
}
