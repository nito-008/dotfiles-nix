{
  config,
  lib,
  pkgs,
  ...
}:
let
  # NixOS exports a store path that long-lived terminals like Herdr can keep
  # across rebuilds. Use a stable path for the system config only.
  useSystemConfig = lib.mkAfter ''
    if [[ $STARSHIP_CONFIG == /nix/store/*-starship.toml ]]; then
      export STARSHIP_CONFIG=/etc/starship.toml
    fi
  '';
in
{
  environment.etc."starship.toml".source =
    (pkgs.formats.toml { }).generate "starship.toml"
      config.programs.starship.settings;
  programs.zsh.promptInit = useSystemConfig;
  programs.bash.promptInit = useSystemConfig;

  # Ref: https://gist.github.com/mIcHyAmRaNe/a6ee5ca3311d61ae6f181e691643925d
  #
  # Prompt layout (two-line):
  #   Line 1: ┌──(username❄ hostname)-[󰉋 directory] git_branch git_status ... modules time
  #   Line 2: └─󰛓
  programs.starship = {
    enable = true;
    settings = {
      "$schema" = "https://starship.rs/config-schema.json";
      scan_timeout = 100; # ms (default: 30)
      format = ''
        [┌──''\\(](bold green)''$username❄ ''$hostname[''\\)-''\\[](bold green)[󰉋 ](bold blue)''$directory[''\\]](bold green) ''$git_branch''$git_status''$aws''$azure''$buf''$bun''$c''$cmake''$cobol''$conda''$container''$crystal''$daml''$dart''$deno''$docker_context''$dotnet''$elixir''$elm''$erlang''$fennel''$fossil_branch''$fossil_metrics''$gcloud''$gleam''$go''$guix_shell''$gradle''$haskell''$haxe''$helm''$java''$julia''$kotlin''$kubernetes''$lua''$meson''$hg_branch''$nats''$nim''$nix_shell''$nodejs''$ocaml''$odin''$opa''$openstack''$perl''$php''$pijul_channel''$pulumi''$purescript''$python''$quarto''$rlang''$raku''$red''$ruby''$rust''$scala''$shell''$shlvl''$singularity''$solidity''$spack''$swift''$terraform''$typst''$vagrant''$vlang''$vcsh''$zig''$time
        [└─](bold green)[󰛓 ](bold blue)
      '';
      username = {
        style_root = "bold red";
        style_user = "bold blue";
        format = "[$user]($style)";
        show_always = true;
        disabled = false;
      };
      hostname = {
        ssh_only = false;
        ssh_symbol = "";
        trim_at = "";
        format = "[$ssh_symbol$hostname]($style)";
        style = "bold blue";
        disabled = false;
      };
      directory = {
        truncation_length = 1;
        truncate_to_repo = false;
        format = "[$read_only$path]($style)";
        style = "bold blue";
        disabled = false;
        read_only = " ";
        read_only_style = "bold red";
        truncation_symbol = "";
      };
      character = {
        success_symbol = "[](bold blue)";
        error_symbol = "[](bold red)";
        disabled = false;
      };
      continuation_prompt = "[...](bold blue)";
      time = {
        disabled = false;
        format = " [$time]($style)";
        time_format = "%H:%M";
        style = "bold yellow";
      };
      git_branch = {
        format = "[$symbol$branch]($style) ";
        symbol = " ";
        disabled = false;
      };
      git_state = {
        disabled = false;
        conflicted = "!";
        modified = "~";
        staged = "✓";
      };
      gcloud.disabled = true;
      # Language/tool symbols (Nerd Font glyphs shown when inside a relevant project directory)
      package.symbol = "󰏗 ";
      aws.symbol = "  ";
      buf.symbol = " ";
      c.symbol = " ";
      conda.symbol = " ";
      crystal.symbol = " ";
      dart.symbol = " ";
      docker_context.symbol = " ";
      elixir.symbol = " ";
      elm.symbol = " ";
      fennel.symbol = " ";
      fossil_branch.symbol = " ";
      golang.symbol = " ";
      guix_shell.symbol = " ";
      haskell.symbol = " ";
      haxe.symbol = " ";
      hg_branch.symbol = " ";
      java.symbol = " ";
      julia.symbol = " ";
      kotlin.symbol = " ";
      lua.symbol = " ";
      memory_usage.symbol = "󰍛 ";
      meson.symbol = "󰔷 ";
      nim.symbol = "󰆥 ";
      nix_shell.symbol = " ";
      nodejs.symbol = " ";
      ocaml.symbol = " ";
      perl.symbol = " ";
      php.symbol = " ";
      pijul_channel.symbol = " ";
      python.symbol = " ";
      rlang.symbol = "󰟔 ";
      ruby.symbol = " ";
      rust.symbol = "󱘗 ";
      scala.symbol = " ";
      swift.symbol = " ";
      zig.symbol = " ";
    };
  };
}
