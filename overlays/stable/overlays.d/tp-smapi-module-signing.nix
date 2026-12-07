# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
_final: prev: {
  # Applied via `kernelPackagesExtensions` so it reaches every kernel package
  # set this nixpkgs builds with `linuxKernel.packagesFor` (e.g. the
  # `linuxPackages_6_18` LTS kernel). nix-cachyos-kernel's pinned package
  # sets come from its own nixpkgs, so overlays/cachyos applies these
  # extensions to them explicitly.
  kernelPackagesExtensions =
    (prev.kernelPackagesExtensions or [])
    ++ [
      (
        final: prev': let
          kbuild = "${final.kernel.dev}/lib/modules/${final.kernel.modDirVersion}/build";
          modDir = "kernel/drivers/firmware";
        in {
          # tp_smapi's installPhase copies the built .ko files by hand
          # instead of going through Kbuild's `modules_install`, and its
          # makeFlags don't include `kernel.commonMakeFlags` -- so it never
          # picks up nixpkgs' `cmd_sign` override (kmodigest). The kernel
          # only invokes module signing from `modules_install`, not from
          # `modules` (plain build), so no per-module `.ko.cer` was ever
          # produced -- which `pkgs/os-specific/linux/kmod/aggregator.nix`
          # requires for every module in `modules.dep` when
          # `CONFIG_MODULE_SIG=y`. Driving `modules_install` ourselves (the
          # same thing its own `install` Makefile target does, minus the
          # hardcoded system paths and the `depmod` call that target makes)
          # gets both the copy and the signing for free.
          tp_smapi = prev'.tp_smapi.overrideAttrs (old: {
            makeFlags = (old.makeFlags or []) ++ final.kernel.commonMakeFlags;
            installPhase = ''
              runHook preInstall
              make -C ${kbuild} M=$PWD O=${kbuild} $makeFlags modules_install \
                INSTALL_MOD_PATH=$out \
                INSTALL_MOD_DIR=${modDir}
              # Rename hdaps.ko(.cer/.xz) -> hdapsd.ko(.cer/.xz), whichever
              # siblings modules_install actually produced (compression and
              # signing are both config-dependent).
              for f in "$out/lib/modules/${final.kernel.modDirVersion}/${modDir}"/hdaps.ko*; do
                mv "$f" "''${f/hdaps.ko/hdapsd.ko}"
              done
              runHook postInstall
            '';
          });
        }
      )
    ];
}
