# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
{
  inputs,
  lib,
  ...
}: final: prev: let
  # `overlays.pinned` takes the kernels from nix-cachyos-kernel's own
  # nixpkgs, so they match what upstream's Hydra pushes to
  # cache.lantian.pub and are substituted rather than built.
  pinned = (inputs.nix-cachyos-kernel.overlays.pinned final prev).cachyosKernels;
in {
  # That nixpkgs never sees our overlays, so apply our
  # `kernelPackagesExtensions` (e.g. the tp_smapi module-signing fix) to
  # each kernel package set here. `extend` leaves the kernel itself, and
  # every module the extensions don't touch, identical to upstream's, so
  # those stay cached; only the overridden modules are built.
  cachyosKernels =
    lib.mapAttrs (
      name: kernelPackages:
        if lib.hasPrefix "linuxPackages-" name && kernelPackages ? extend
        then kernelPackages.extend (lib.composeManyExtensions (final.kernelPackagesExtensions or []))
        else kernelPackages
    )
    pinned;
}
