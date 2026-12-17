@PACKAGE_INIT@

include_guard(GLOBAL)

find_program(CEEDLING_RUBY_EXECUTABLE NAMES ruby ruby.exe REQUIRED)

find_program(CEEDLING_SCRIPT NAMES ceedling.rb REQUIRED)

get_filename_component(_ceedling_bin_dir "${CEEDLING_SCRIPT}" DIRECTORY)

get_filename_component(CEEDLING_GEM_HOME "${_ceedling_bin_dir}/../gems" ABSOLUTE)

function(_ceedling_execute)
    execute_process(
        COMMAND
        "${CMAKE_COMMAND}"
        -E
        env
        "GEM_HOME=${CEEDLING_GEM_HOME}"
        "GEM_PATH=${CEEDLING_GEM_HOME}"
        "${CEEDLING_RUBY_EXECUTABLE}"
        "${CEEDLING_SCRIPT}"
        ${ARGN}
        RESULT_VARIABLE
        _result
    )

    if(NOT _result EQUAL 0)
        message(FATAL_ERROR "Ceedling execution failed: ${_result}")
    endif()
endfunction()

function(ceedling_generate_mocks)
    cmake_parse_arguments(ARG "" "PROJECT;WORKING_DIRECTORY" "" ${ARGN})

    if(NOT ARG_PROJECT)
        message(FATAL_ERROR "ceedling_generate_mocks: PROJECT required")
    endif()

    if(NOT ARG_WORKING_DIRECTORY)
        get_filename_component(
            ARG_WORKING_DIRECTORY
            "${ARG_PROJECT}"
            DIRECTORY
            ABSOLUTE
            BASE_DIR "${CMAKE_CURRENT_SOURCE_DIR}"
        )
    endif()

    execute_process(
        COMMAND
        "${CMAKE_COMMAND}"
        -E
        env
        "GEM_HOME=${CEEDLING_GEM_HOME}"
        "GEM_PATH=${CEEDLING_GEM_HOME}"
        "${CEEDLING_RUBY_EXECUTABLE}"
        "${CEEDLING_SCRIPT}"
        --project
        "${ARG_PROJECT}"
        gen:mocks:all
        WORKING_DIRECTORY
        "${ARG_WORKING_DIRECTORY}"
        RESULT_VARIABLE
        _result
    )

    if(NOT _result EQUAL 0)
        message(FATAL_ERROR "Ceedling mock generation failed")
    endif()
endfunction()

function(ceedling_add_test)
    cmake_parse_arguments(ARG "" "NAME;PROJECT;WORKING_DIRECTORY" "" ${ARGN})

    if(NOT ARG_NAME OR NOT ARG_PROJECT)
        message(FATAL_ERROR "ceedling_add_test requires NAME and PROJECT")
    endif()

    if(NOT ARG_WORKING_DIRECTORY)
        get_filename_component(
            ARG_WORKING_DIRECTORY
            "${ARG_PROJECT}"
            DIRECTORY
            ABSOLUTE
            BASE_DIR "${CMAKE_CURRENT_SOURCE_DIR}"
        )
    endif()

    add_custom_target(
        ${ARG_NAME}
        COMMAND
            "${CMAKE_COMMAND}" -E env "GEM_HOME=${CEEDLING_GEM_HOME}" "GEM_PATH=${CEEDLING_GEM_HOME}"
            "${CEEDLING_RUBY_EXECUTABLE}" "${CEEDLING_SCRIPT}" --project "${ARG_PROJECT}" test:all
        WORKING_DIRECTORY "${ARG_WORKING_DIRECTORY}"
        USES_TERMINAL
        VERBATIM
    )

    add_test(
        NAME ${ARG_NAME}
        COMMAND
            "${CMAKE_COMMAND}" -E env "GEM_HOME=${CEEDLING_GEM_HOME}" "GEM_PATH=${CEEDLING_GEM_HOME}"
            "${CEEDLING_RUBY_EXECUTABLE}" "${CEEDLING_SCRIPT}" --project "${ARG_PROJECT}" test:all
    )
endfunction()
