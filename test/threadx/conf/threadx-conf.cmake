# ARM_NONE_TRIPLETS_OPTION_FILE payload for the m4-custom-conf preset: the
# triplet includes this file in every port-install process (it is part of the
# ABI hash through VCPKG_ENV_PASSTHROUGH + VCPKG_HASH_ADDITIONAL_FILES); only
# the threadx portfile reads THREADX_CUSTOM_CONF_FILE, which copies the file
# in as common/inc/tx_custom.h, wires it into the generated tx_user.h and
# installs both to include/ — the project-config -> port -> include loop.
set(THREADX_CUSTOM_CONF_FILE "${CMAKE_CURRENT_LIST_DIR}/tx_custom.h")
