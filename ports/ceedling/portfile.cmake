set(VCPKG_POLICY_EMPTY_PACKAGE enabled)

if(NOT TARGET_TRIPLET STREQUAL _HOST_TRIPLET)
    message(FATAL_ERROR "ceedling is a host-only port; please mark it as a host port in your dependencies.")
endif()

configure_file(
    "${CMAKE_CURRENT_LIST_DIR}/CeedlingConfig.cmake"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/CeedlingConfig.cmake"
    @ONLY
)
