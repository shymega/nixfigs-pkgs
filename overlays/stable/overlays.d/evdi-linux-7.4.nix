# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
_final: prev: {
  # Applied via `kernelPackagesExtensions`, like tp-smapi-module-signing, so
  # it reaches both the CachyOS package sets and the LTS ones.
  kernelPackagesExtensions =
    (prev.kernelPackagesExtensions or [])
    ++ [
      (_: prev': {
        # Linux 7.4 moved <drm/drm_fb_helper.h> to
        # <drm/clients/drm_fbdev_helper.h> and dropped the CRTC/plane
        # `.reset` hooks in favour of `.atomic_create_state`. The patch
        # guards both changes, so pre-7.4 kernels build unchanged.
        evdi = prev'.evdi.overrideAttrs (old: {
          patches = (old.patches or []) ++ [../../../pkgs/evdi/evdi-linux-7.4.patch];
        });
      })
    ];
}
