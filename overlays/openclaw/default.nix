# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
{inputs, ...}: final: prev:
# Only apply when stdenv exists (real nixpkgs, not flake check)
if prev ? stdenv
then inputs.nix-openclaw.overlays.default final prev
else {}
