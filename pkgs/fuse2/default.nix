# SPDX-FileCopyrightText: Nixpkgs/NixOS contributors
#
# SPDX-License-Identifier: MIT
#
# FUSE 2, vendored from the fuse_2 branch of nixos-26.05's
# pkgs/os-specific/linux/fuse/common.nix. Nixpkgs dropped fuse2 after
# 26.05; it is kept here only as a dependency of encfs.
{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchpatch,
  util-linux,
  gettext,
  shadow,
  autoreconfHook,
  runtimeShell,
}:
stdenv.mkDerivation rec {
  pname = "fuse";
  version = "2.9.9";

  src = fetchFromGitHub {
    owner = "libfuse";
    repo = "libfuse";
    rev = "${pname}-${version}";
    hash = "sha256-dgjM6M7xk5MHi9xPyCyvF0vq0KM8UCsEYBcMhkrdvfs=";
  };

  patches =
    lib.optional (stdenv.hostPlatform.isAarch64 || stdenv.hostPlatform.isLoongArch64)
    (fetchpatch {
      url = "https://github.com/libfuse/libfuse/commit/914871b20a901e3e1e981c92bc42b1c93b7ab81b.patch";
      sha256 = "1w4j6f1awjrycycpvmlv0x5v9gprllh4dnbjxl4dyl2jgbkaw6pa";
    })
    ++ [
      ./fuse2-Do-not-set-FUSERMOUNT_DIR.patch
      (fetchpatch {
        url = "https://gitweb.gentoo.org/repo/gentoo.git/plain/sys-fs/fuse/files/fuse-2.9.9-closefrom-glibc-2-34.patch?id=8a970396fca7aca2d5a761b8e7a8242f1eef14c9";
        sha256 = "sha256-ELYBW/wxRcSMssv7ejCObrpsJHtOPJcGq33B9yHQII4=";
      })
      ./fuse2-gettext-0.25.patch
    ];

  nativeBuildInputs = [
    autoreconfHook
    gettext
  ];

  outputs = [
    "bin"
    "out"
    "dev"
    "man"
  ];

  # Ensure that FUSE calls the setuid wrapper, not
  # $out/bin/fusermount. It falls back to calling fusermount in
  # $PATH, so it should also work on non-NixOS systems.
  env.NIX_CFLAGS_COMPILE = ''-DFUSERMOUNT_DIR="/run/wrappers/bin"'';

  preConfigure = ''
    substituteInPlace lib/mount_util.c \
      --replace-fail "/bin/mount" "${lib.getBin util-linux}/bin/mount" \
      --replace-fail "/bin/umount" "${lib.getBin util-linux}/bin/umount"
    substituteInPlace util/mount.fuse.c \
      --replace-fail "/bin/sh" "${runtimeShell}"

    export MOUNT_FUSE_PATH=$bin/bin

    # Do not install these files for fuse2 which are not useful for NixOS.
    export INIT_D_PATH=$TMPDIR/etc/init.d
    export UDEV_RULES_PATH=$TMPDIR/etc/udev/rules.d

    # This is for `setuid=`, and needs root permission anyway.
    # No need to use the SUID wrapper.
    substituteInPlace util/mount.fuse.c \
      --replace-fail '"su"' '"${lib.getBin shadow.su}/bin/su"'
  '';

  # No tests for fuse2.
  doCheck = false;
  doInstallCheck = true;

  # Don't pull in SUID `fusermount` binaries into development environment.
  propagatedBuildOutputs = ["out"];

  meta = {
    description = "Library that allows filesystems to be implemented in user space";
    homepage = "https://github.com/libfuse/libfuse";
    changelog = "https://github.com/libfuse/libfuse/releases/tag/fuse-${version}";
    platforms = lib.platforms.linux;
    license = with lib.licenses; [
      gpl2Only
      lgpl21Only
    ];
    outputsToInstall = ["bin"];
  };
}
