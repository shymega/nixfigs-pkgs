# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
_final: prev: {
  pythonPackagesExtensions =
    prev.pythonPackagesExtensions
    ++ [
      (_pyFinal: pyPrev: {
        # xmlschema >=4.2.0 sandboxes local file access by default, so
        # pysaml2's own schema-validation tests reject the absolute paths
        # they pass it (test_schema_validator.py). pysaml2 is only pulled
        # in as a nativeCheckInput of matrix-synapse, so its test failures
        # break that build even though the saml2 extra isn't enabled.
        # https://github.com/IdentityPython/pysaml2/issues/947
        pysaml2 = pyPrev.pysaml2.overridePythonAttrs (_old: {
          doCheck = false;
        });
      })
    ];
}
