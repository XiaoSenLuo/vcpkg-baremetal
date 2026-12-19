# ARM_NONE_TRIPLETS_OPTION_FILE payload for the m4-freertos preset: hands the
# project's FreeRTOSConfig.h to the threadx portfile (FREERTOS_CUSTOM_CONF_
# FILE); the compatibility layer is built against it and the same file is
# installed to include/freertos-threadx/, so the demo compiles against the
# exact configuration the layer was built with.
set(FREERTOS_CUSTOM_CONF_FILE "${CMAKE_CURRENT_LIST_DIR}/FreeRTOSConfig.h")
