#!/usr/bin/env python3
###############################################################################
# (c) Crown copyright Met Office. All rights reserved.
# The file LICENCE, distributed with this code, contains details of the terms
# under which the code may be used.
###############################################################################
# Some of the content of this file has been produced with the assistance of
# Met Office Github Copilot Enterprise.
"""Test harness for the field_cache_to_collection_test integration test.
Checks that selected fields are cached and updated, while unselected fields
leave cached values unchanged.

"""
from sys import argv as sys_argv
from testframework import MpiTest, TestEngine, TestFailed
from field_output_utils import uniform_field_data, extract_field_and_compare


class Field_CacheToCollectionTest(MpiTest):
    """Validate field caching to a collection and selection behavior."""

    def __init__(self):
        """Initialise the test case.
        Configure the Fortran executable to run with 6 MPI processes.
        """
        super().__init__([sys_argv[1]], processes=6)

    def test(self, returncode: int, out: str, err: str) -> str:
        """Validate test output.
        Parse the program output and compare field values on every MPI rank.
        Args:
            returncode: Exit code from the Fortran executable
            out: Standard output from the executable
            err: Standard error from the executable
        Returns:
            Success message if test passes
        Raises:
            TestFailed: If returncode != 0 or field values don't match expected
        """
        # Check that the executable exited successfully
        if returncode != 0:
            message = f"Test program failed with exit code: {returncode}"
            raise TestFailed(message,
                             stdout=out,
                             stderr=err)

        # Ignore cray warning
        out = out.replace(
            "[CRAYBLAS_WARNING] Application linked against multiple cray-libsci libraries",
            ""
        )

        # Setup expected field values for comparison
        initial_value = uniform_field_data(6, [1.1] * 27)
        changed_value = uniform_field_data(6, [2.2] * 27)

        extract_field_and_compare('field_before_caching', initial_value, out, err)
        extract_field_and_compare('field_after_caching', initial_value, out, err)
        extract_field_and_compare('field_after_change', changed_value, out, err)
        extract_field_and_compare('field_after_ignored_update', initial_value, out, err)
        extract_field_and_compare('field_after_overwrite', changed_value, out, err)
        return "Field cache-to-collection test passed"


if __name__ == '__main__':
    TestEngine.run(Field_CacheToCollectionTest())
