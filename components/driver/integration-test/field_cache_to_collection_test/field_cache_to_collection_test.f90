!-----------------------------------------------------------------------------
! (C) Crown copyright Met Office. All rights reserved.
! The file LICENCE, distributed with this code, contains details of the terms
! under which the code may be used.
!-----------------------------------------------------------------------------
! Some of the content of this file has been produced with the assistance of
! Met Office Github Copilot Enterprise.

!> @brief Integration test for caching fields to a field collection
!> @details Checks that selected fields are added to and updated in a field
!>          collection, while unselected fields leave the collection unchanged.

program field_cache_to_collection_test

  use constants_mod,                     only : i_def
  use field_cache_to_collection_alg_mod, only : cache_field_to_collection
  use field_collection_mod,              only : field_collection_type
  use fs_continuity_mod,                 only : W3
  use function_space_mod,                only : function_space_type
  use function_space_collection_mod,     only : function_space_collection
  use log_mod,                           only : log_event, &
                                                log_scratch_space, &
                                                LOG_LEVEL_ERROR
  use test_helpers_mod,                  only : print_test_field
  use test_tiny_world_mod,               only : initialise_tiny_world, &
                                                finalise_tiny_world,   &
                                                mesh

  implicit none

  ! Initialize the tiny world test infrastructure
  call initialise_tiny_world()
  call run_test_64()
  ! Clean up test infrastructure
  call finalise_tiny_world()

contains

  !> @brief Runs the field-to-collection test for 64-bit real fields
  !> @details
  !>   Verifies that matching fields are cached, non-matching fields do not
  !>   alter the cache, and a matching field updates an existing cached value.
  subroutine run_test_64()

    use, intrinsic :: iso_fortran_env, only : real64

    use field_real64_mod, only : field_real64_type
    use test_field_mod,   only : test_field_64_type

    implicit none

    type(function_space_type), pointer :: w3_fs

    type(field_real64_type), target :: field_cache_field
    type(field_real64_type), pointer :: field_cache_field_ptr
    type(field_real64_type), pointer :: cached_field_ptr
    type(test_field_64_type), allocatable, target :: source_test_field
    type(test_field_64_type), allocatable, target :: cached_test_field
    real(real64), pointer :: field_values(:)

    type(field_collection_type), target :: cached_fields
    type(field_collection_type), target :: ignored_fields
    type(field_collection_type), pointer :: cached_fields_ptr
    type(field_collection_type), pointer :: ignored_fields_ptr

    ! Retrieve the W3 function space from the mesh
    w3_fs => function_space_collection%get_fs(mesh, 0, 0, W3)
    call field_cache_field%initialise(w3_fs, name = "field_cache_field")
    field_cache_field_ptr => field_cache_field
    cached_fields_ptr => cached_fields
    ignored_fields_ptr => ignored_fields
    call cached_fields%initialise(name = "cached_fields", table_len = 100_i_def)
    call ignored_fields%initialise(name = "ignored_fields", table_len = 100_i_def)

    ! Create a test field wrapper for the source field
    allocate(source_test_field, source=test_field_64_type(field_cache_field_ptr))
    field_values => source_test_field%get_data()
    field_values = 1.1_real64
    call source_test_field%copy_to_lfric()

    call print_test_field(source_test_field, "field_before_caching")

    call cache_field_to_collection(cached_fields_ptr, &
                                   (/"field_cache_field"/), field_cache_field)
    call cached_fields%get_field("field_cache_field", cached_field_ptr)
    allocate(cached_test_field, source=test_field_64_type(cached_field_ptr))
    call print_test_field(cached_test_field, "field_after_caching")

    field_values = 2.2_real64
    call source_test_field%copy_to_lfric()
    call print_test_field(source_test_field, "field_after_change")

    ! An unselected field must not modify an existing cached value.
    call cache_field_to_collection(cached_fields_ptr, &
                                   (/"another_field"/), field_cache_field)
    call print_test_field(cached_test_field, "field_after_ignored_update")

    ! Nor should an unselected field be added to an empty collection.
    call cache_field_to_collection(ignored_fields_ptr, &
                                   (/"another_field"/), field_cache_field)
    if (ignored_fields%get_length() /= 0) then
      call log_event("An unselected field was added", LOG_LEVEL_ERROR)
    end if

    ! A selected field updates its existing cached copy.
    call cache_field_to_collection(cached_fields_ptr, &
                                   (/"field_cache_field"/), field_cache_field)
    call print_test_field(cached_test_field, "field_after_overwrite")

  end subroutine run_test_64

end program field_cache_to_collection_test
