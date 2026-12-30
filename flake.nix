# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
{
  description = "Packages for my NixOS Flakes";

  outputs = inputs: let
    inherit (inputs) self;
    genPkgs = system:
      import inputs.nixpkgs {
        inherit system;
        overlays = builtins.attrValues self.overlays;
        config = self.nixpkgs-config;
      };

    systems = [
      "x86_64-linux"
      "aarch64-linux"
    ];

    treeFmtEachSystem = f: inputs.nixpkgs.lib.genAttrs systems (system: f inputs.nixpkgs.legacyPackages.${system});
    treeFmtEval = treeFmtEachSystem (
      pkgs:
        inputs.nixfigs-helpers.inputs.treefmt-nix.lib.evalModule pkgs inputs.nixfigs-helpers.helpers.formatter
    );

    forEachSystem = inputs.nixpkgs.lib.genAttrs systems;
  in {
    # for `nix fmt`
    formatter = treeFmtEachSystem (pkgs: treeFmtEval.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper);
    # for `nix flake check`
    checks =
      treeFmtEachSystem (pkgs: {
        formatting = treeFmtEval.${pkgs}.config.build.wrapper;
      })
      // forEachSystem (system: {
        pre-commit-check = import "${inputs.nixfigs-helpers.helpers.checks}" {
          inherit self system;
          inherit (inputs.nixfigs-helpers) inputs;
          inherit (inputs.nixpkgs) lib;
        };
      });
    devShells = forEachSystem (
      system: let
        pkgs = genPkgs system;
      in
        import inputs.nixfigs-helpers.helpers.devShells {inherit pkgs self system;}
    );
    nixpkgs-config = {
      allowBroken = true;
      allowInsecurePredicate = _: true;
      allowUnfree = true;
      allowUnsupportedSystem = false;
      segger-jlink.acceptLicense = true;
    };
    overlays = import ./overlays {
      inherit inputs;
    };
  };
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs?ref=nixpkgs-unstable";
    nixpkgs-master.url = "github:NixOS/nixpkgs?ref=master";
    nixpkgs-shymega.url = "github:shymega/nixpkgs?ref=shymega/staging";
    nixfigs-helpers = {
      url = "github:shymega/nixfigs-helpers";
      # Break the nixfigs-helpers -> nixfigs-pkgs cycle by pointing it
      # back at this flake.
      inputs.nixfigs-pkgs.follows = "";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-compat.follows = "nixfigs-helpers/flake-compat";
    agenix.follows = "nixfigs-helpers/agenix";
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-alien = {
      url = "github:thiagokokada/nix-alien";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    dzr-taskwarrior-recur = {
      url = "github:shymega/dzr-taskwarrior-recur";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    breezy-desktop = {
      url = "git+https://github.com/shymega/breezy-desktop?ref=shymega/add-nix-flake-support&submodules=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    shypkgs-public = {
      url = "github:shymega/shypkgs-public";
      # Break the shypkgs-public -> nixfigs-pkgs cycle by pointing it
      # back at this flake.
      inputs.nixfigs-pkgs.follows = "";
      inputs.nixfigs-helpers.follows = "nixfigs-helpers";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.nixpkgs-master.follows = "nixpkgs-master";
    };
    shypkgs-private = {
      url = "github:shymega/shypkgs-private";
      # Break the shypkgs-private -> nixfigs-pkgs cycle by pointing it
      # back at this flake.
      inputs.nixfigs-pkgs.follows = "";
      inputs.nixfigs-helpers.follows = "nixfigs-helpers";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-doom-emacs-unstraightened = {
      url = "github:marienz/nix-doom-emacs-unstraightened";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    devenv = {
      url = "github:cachix/devenv?ref=v2.4.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-cachyos-kernel = {
      # Keeps its own nixpkgs so `overlays.pinned` matches upstream's
      # binary cache; see overlays/cachyos.
      url = "github:xddxdd/nix-cachyos-kernel?ref=release";
    };
    nix-openclaw = {
      url = "github:openclaw/nix-openclaw";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hyprnix = {
      url = "github:shymega/hyprnix?ref=shymega/nix-gcc-stdenv-fixes";
    };
    waybar = {
      url = "github:Alexays/Waybar?rev=5be86bc23f09cb9ae8d73cff5c56aa50c669e1cc";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    claude-code = {
      # Keeps its own nixpkgs so its packages match what upstream pushes
      # to claude-code.cachix.org; see overlays/claude-code.
      url = "github:sadjow/claude-code-nix";
    };
    atuin.url = "github:atuinsh/atuin?ref=v18.30.0";
    flox.url = "github:flox/flox?ref=v1.21.1";
  };
}
