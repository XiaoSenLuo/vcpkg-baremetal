# CMock is two things: a pure-Ruby mock generator (lib/cmock.rb + plugins)
# that runs during the consumer's build, and a small C runtime (src/cmock.c)
# that the generated mocks link against together with Unity. The port
# installs both: the generator under tools/cmock, and the runtime as
# unofficial::cmock::cmock. The Ruby interpreter itself comes from the
# shared vcpkg-tool-ruby host dependency.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO ThrowTheSwitch/CMock
    REF "v${VERSION}"
    SHA512
        53874bb95101d91296cf060699a73d64996fc59c4df0abdc069081bedef03e6983d9fc4a4545729b6f9154cbd074334c33f7ade34db712b120f097a216e44c48
    HEAD_REF master
)

find_program(
    RUBY
    NAMES ruby ruby${VCPKG_HOST_EXECUTABLE_SUFFIX}
    PATHS "${CURRENT_HOST_INSTALLED_DIR}/tools/ruby" "${CURRENT_HOST_INSTALLED_DIR}/tools/ruby/bin"
    ENV PATH
    NO_DEFAULT_PATH
    REQUIRED
)

get_filename_component(RUBY_DIR "${RUBY}" DIRECTORY)
vcpkg_add_to_path(PREPEND "${RUBY_DIR}")

vcpkg_execute_required_process(
    COMMAND "${RUBY}" --version
    WORKING_DIRECTORY "${CURRENT_BUILDTREES_DIR}"
    LOGNAME "ruby-version"
    OUTPUT_VARIABLE RUBY_VERSION_OUTPUT
    OUTPUT_STRIP_TRAILING_WHITESPACE
)
if(NOT RUBY_VERSION_OUTPUT MATCHES "^ruby ([0-9]+)\.")
    message(FATAL_ERROR "ruby failed to run: '${RUBY_VERSION_OUTPUT}'")
endif()
if(CMAKE_MATCH_1 LESS 3)
    message(FATAL_ERROR "ruby is too old for cmock (needs >= 3.0): '${RUBY_VERSION_OUTPUT}'")
endif()

# cmock.rb requires ../config/production_environment, so lib/ and config/
# must stay siblings under tools/cmock
file(COPY "${SOURCE_PATH}/lib" "${SOURCE_PATH}/config" DESTINATION "${CURRENT_PACKAGES_DIR}/tools/cmock")

# the generator also requires Unity's Ruby tooling (auto/type_sanitizer),
# which lives in a git submodule and is therefore absent from the release
# tarball; vendor it under tools/cmock/vendor/unity, the layout cmock.rb
# checks for in a git checkout. v2.7.0 matches the unity port.
vcpkg_from_github(
    OUT_SOURCE_PATH UNITY_TOOL_SOURCE_PATH
    REPO ThrowTheSwitch/Unity
    REF "v2.7.0"
    SHA512
        261ca0e7ca882cb702af287e2478d64d365eba77b8fe1d45691274e55df7f2d28de2b0d75fd6e828eef8ead14b184392aace2b9615a07a652c1573dfc499eb99
    HEAD_REF master
)
file(COPY "${UNITY_TOOL_SOURCE_PATH}/auto" DESTINATION "${CURRENT_PACKAGES_DIR}/tools/cmock/vendor/unity")

# the C runtime: upstream has no consumer-facing build for it, so the port
# builds src/cmock.c with its own CMakeLists.txt
file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}")
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cmock CONFIG_PATH lib/cmake/cmock)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# like the gtest port, also ship the runtime source so consumers can compile
# it directly into their test build (e.g. baremetal cross builds whose flags
# do not match the prebuilt library) instead of linking unofficial::cmock::cmock
file(INSTALL "${SOURCE_PATH}/src/cmock.c" DESTINATION "${CURRENT_PACKAGES_DIR}/src")

configure_file(
    "${CMAKE_CURRENT_LIST_DIR}/cmockConfig.cmake.in"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/cmockConfig.cmake"
    @ONLY
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.txt")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
