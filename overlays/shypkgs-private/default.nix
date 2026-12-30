# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
# Names each package, rather than using `overlays.default`, so that the
# private repo is only fetched when one of them is used.
{inputs}: _: prev: let
  packages = inputs.shypkgs-private.packages.${prev.stdenv.hostPlatform.system};
in {
  inherit (packages) backup-home sync-to;
  # Not `scripts`, which callPackage would pass to mpv and others.
  shymega-scripts = packages.scripts;
}
