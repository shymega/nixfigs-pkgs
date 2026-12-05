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

  defaultOverlays = with inputs; let
    openclawOverlaySafe = final: prev:
    # Only apply when stdenv exists (real nixpkgs, not flake check)
      if prev ? stdenv
      then inputs.nix-openclaw.overlays.default final prev
      else {};
    hyprnixOverlaySafe = _: prev: let
      inherit (prev.stdenv.hostPlatform) system;
      hyprnixPkgs = hyprnix.packages.${system} or {};
      # Only rescan CRTCs on re-enable, not on disable, so a DPMS-off-induced
      # connector flap doesn't force a full CRTC reassignment/modeset. See
      # pkgs/aquamarine/aquamarine-dpms-crtc-churn.patch.
      #
      # DisplayLink/evdi devices have no render node, so registering them
      # with a primary GPU makes aquamarine try (and fail/time out) to stand
      # up a renderer on them -- the actual cause of the long Hyprland
      # startup stall and black DisplayLink panels, not the atomic-commit
      # path AQ_NO_ATOMIC targets (hyprwm/aquamarine #22). See
      # pkgs/aquamarine/aquamarine-displaylink-no-render.patch.
      aquamarine = hyprnixPkgs.aquamarine.overrideAttrs (old: {
        patches =
          (old.patches or [])
          ++ [
            ../pkgs/aquamarine/aquamarine-dpms-crtc-churn.patch
            ../pkgs/aquamarine/aquamarine-displaylink-no-render.patch
          ];
      });
      # Stock hyprlock aborts (SIGABRT, RASSERT at hyprlock.cpp:412) the
      # instant it sees a POLLHUP on any polled fd -- including its own
      # Wayland connection during a DPMS/monitor-reconnect or suspend/resume
      # cycle (hyprwm/hyprlock #991), which upstream's own SessionLockManager
      # confirms can flash Hyprland's "lockdead" screen. The real fix
      # (hyprwm/hyprlock #1052, unmerged) makes that a graceful, logged exit(1)
      # instead of an abort. hyprlock has no aquamarine dependency, so this
      # just needs the patch, not relinkPatchedDeps.
      #
      # The pinned hyprlock revision also predates upstream commit 5a8cc09
      # ("defines: remove using namespace Hyprgraphcs"), so its global
      # `using namespace Hyprgraphics;` in src/defines.hpp clashes with the
      # `Hyprgraphics::CImage` class added by newer hyprgraphics, making
      # hyprlock's own widget `CImage` an ambiguous reference and failing
      # the build. Backport that commit's header changes until the pin
      # catches up.
      hyprlock = hyprnixPkgs.hyprlock.overrideAttrs (old: {
        patches =
          (old.patches or [])
          ++ [
            ../pkgs/hyprlock/hyprlock-graceful-disconnect.patch
            ../pkgs/hyprlock/hyprlock-hyprgraphics-namespace-clash.patch
          ];
      });
      # v0.7.0 dropped `wayland` from buildInputs while CMakeLists.txt still
      # pkg_check_modules()s wayland-client directly, so the stock package
      # fails to configure (hyprwm/hyprtoolkit upstream regression). Also
      # relink its own propagated aquamarine to the patched one above, so
      # this is the single fully-patched derivation every other package
      # below gets relinked to -- a package relinked to some other,
      # not-yet-aquamarine-patched hyprtoolkit would resolve to a
      # different (and wrongly-aquamarine'd) derivation than `pkgs.hyprtoolkit`.
      hyprtoolkit = hyprnixPkgs.hyprtoolkit.overrideAttrs (old: {
        buildInputs = (old.buildInputs or []) ++ [prev.wayland];
        propagatedBuildInputs = map (
          dep:
            if lib.getName dep == lib.getName aquamarine
            then aquamarine
            else dep
        ) (old.propagatedBuildInputs or []);
      });
      # hyprlauncher's CMakeLists.txt also pkg_check_modules()s libdrm,
      # pixman-1, icu-uc and fontconfig directly, none of which its own
      # nix/default.nix buildInputs provide (same upstream-regression
      # pattern as hyprtoolkit above).
      hyprlauncher = hyprnixPkgs.hyprlauncher.overrideAttrs (old: {
        buildInputs = (old.buildInputs or []) ++ [prev.libdrm prev.pixman prev.icu prev.fontconfig];
      });
      # None of these expose aquamarine/hyprtoolkit as `.override`-able
      # arguments, so the patched builds have to be swapped in afterwards
      # via overrideAttrs.
      patchedDeps = [aquamarine hyprtoolkit];
      relinkPatchedDeps = pkg: let
        swap = dep: let
          match = lib.findFirst (d: lib.getName d == lib.getName dep) null patchedDeps;
        in
          if match != null
          then match
          else dep;
      in
        pkg.overrideAttrs (old: {
          buildInputs = map swap (old.buildInputs or []);
          propagatedBuildInputs = map swap (old.propagatedBuildInputs or []);
        });
      # hyprnix pins its own nixpkgs (nixos-unstable), which has drifted to
      # glaze 8.x. Hyprland's CMakeLists still find_package()s glaze 7.2.0
      # under CMake's default SameMajorVersion compatibility, so major 8
      # is reported "not found" and the build falls back to a git+network
      # FetchContent that the build sandbox can't perform. nixfigs-pkgs'
      # own nixpkgs pin still has a compatible major-7 glaze, so use that.
      glazeHyprland = prev.glaze.override {
        enableSSL = false;
        enableInterop = false;
      };
      hyprlandGuiutils = relinkPatchedDeps hyprnixPkgs.hyprland-guiutils;
      # hyprland's own postInstall wraps its binary with hyprland-guiutils
      # on PATH -- a runtime dependency wired in via `.override`, not
      # buildInputs/propagatedBuildInputs, so relinkPatchedDeps alone can't
      # reach it. Without this override it keeps resolving to hyprnix's
      # stock hyprland-guiutils, which pulls in the stock (broken)
      # hyprtoolkit and fails the whole build.
      hyprland = relinkPatchedDeps (hyprnixPkgs.hyprland.override {
        glaze-hyprland = glazeHyprland;
        "hyprland-guiutils" = hyprlandGuiutils;
      });
    in
      if hyprnixPkgs ? aquamarine
      then
        hyprnixPkgs
        // {
          inherit aquamarine hyprland hyprlock hyprtoolkit;
          hyprland-guiutils = hyprlandGuiutils;
          hyprlauncher = relinkPatchedDeps hyprlauncher;
          hyprpaper = relinkPatchedDeps hyprnixPkgs.hyprpaper;
          hyprpolkitagent = relinkPatchedDeps hyprnixPkgs.hyprpolkitagent;
          hyprpwcenter = relinkPatchedDeps hyprnixPkgs.hyprpwcenter;
          hyprshutdown = relinkPatchedDeps (hyprnixPkgs.hyprshutdown.override {glaze = glazeHyprland;});
          xdg-desktop-portal-hyprland = relinkPatchedDeps hyprnixPkgs.xdg-desktop-portal-hyprland;
          # nixpkgs' hyprshot wraps whatever `hyprland` it was called with;
          # point it at the overlay's patched derivation instead.
          hyprshot = prev.hyprshot.override {inherit hyprland;};
        }
      else hyprnixPkgs;
  in [
    agenix.overlays.default
    atuin.overlays.default
    breezy-desktop.overlays.default
    devenv.overlays.default
    dzr-taskwarrior-recur.overlays.default
    hyprnixOverlaySafe
    nix-alien.overlays.default
    nix-cachyos-kernel.overlays.pinned
    nix-doom-emacs-unstraightened.overlays.default
    nur.overlays.default
    openclawOverlaySafe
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
