# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
{inputs, ...}: _final: prev: {
  # Take the package from claude-code-nix's own `packages` rather than its
  # `overlays.default`: the overlay would build against our nixpkgs, so the
  # store path would never match what upstream pushes to
  # claude-code.cachix.org.
  claude-code = inputs.claude-code.packages.${prev.stdenv.hostPlatform.system}.claude-code or prev.claude-code;
}
