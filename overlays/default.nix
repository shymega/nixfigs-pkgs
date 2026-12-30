# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
{
  inputs,
  lib ? inputs.nixpkgs.lib,
  ...
}: let
  importStableOverlay = overlay: lib.composeExtensions (_: _: {__inputs = inputs;}) (import (./stable/enabled.d + "/${overlay}"));

  stableOverlays = builtins.readDir ./stable/enabled.d;

  stableOverlaysWithImports =
    lib.mapAttrs' (
      overlay: _: lib.nameValuePair (lib.removeSuffix ".nix" overlay) (importStableOverlay overlay)
    )
    stableOverlays;

  defaultOverlays = with inputs; [
    agenix.overlays.default
    atuin.overlays.default
    breezy-desktop.overlays.default
    (import ./claude-code {inherit inputs;})
    devenv.overlays.default
    dzr-taskwarrior-recur.overlays.default
    (import ./hyprland {inherit inputs lib;})
    nix-alien.overlays.default
    (import ./cachyos {inherit inputs lib;})
    nix-doom-emacs-unstraightened.overlays.default
    nur.overlays.default
    (import ./openclaw {inherit inputs;})
    (import ./shypkgs-private {inherit inputs;})
    shypkgs-public.overlays.default
    waybar.overlays.default
  ];

  customOverlays = [
    (import ./shymega {inherit inputs lib;})
    (import ./unstable {inherit inputs lib;})
  ];
in {
  # Only expose the composed overlay: every consumer applies overlays via
  # `builtins.attrValues self.overlays`, so also exposing the individual
  # stable overlays here would double-apply each of them (already included
  # in `default`) — non-idempotent overlays like nix-output-monitor's patch
  # then fail to apply a second time.
  default = lib.composeManyExtensions (
    defaultOverlays ++ customOverlays ++ (lib.attrValues stableOverlaysWithImports)
  );
}
