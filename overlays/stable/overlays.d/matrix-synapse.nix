# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
_final: prev: {
  # The pysaml2 overlay changes matrix-synapse's derivation hash (pysaml2 is
  # one of its nativeCheckInputs), so it is never substituted from the binary
  # caches and must be built locally. Its full twisted.trial test suite is too
  # heavy for the hosts running it and fails the system build, so skip it.
  matrix-synapse-unwrapped = prev.matrix-synapse-unwrapped.overridePythonAttrs (_old: {
    doCheck = false;
  });
}
