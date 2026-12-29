# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
# Nixpkgs dropped encfs and fuse2 after 26.05; re-add encfs built
# against a vendored fuse2.
_final: prev: {
  encfs = prev.callPackage ../../../pkgs/encfs {
    fuse = prev.callPackage ../../../pkgs/fuse2 {};
  };
}
