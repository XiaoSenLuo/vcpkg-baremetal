set(VCPKG_POLICY_EMPTY_PACKAGE enabled)

# Ceedling is a pure-Ruby host tool: it has no build of its own, so this port
# installs the published gem (which vendors Unity/CMock/CException sources)
# into a private gem home under tools/ceedling and generates a launcher .bat.
# The interpreter comes from the shared vcpkg-tool-ruby host dependency.
#
# Gem closure (all pure Ruby, no transitive dependencies beyond this list):
# rake 13.2.1 and benchmark 0.4.0 already ship with RubyInstaller 3.4.9.

# dependency-first order with --ignore-dependencies per gem: the closure is
# verified by hand (see the comment above), and `gem install --local FILE`
# resolves dependencies only against "repositories", never against the
# already-installed set, so resolution must be skipped entirely
set(GEMS
    unicode-emoji-4.3.0
    parallel-1.28.0
    constructor-2.0.0
    thor-1.5.0
    deep_merge-1.2.2
    unicode-display_width-3.1.5
    ceedling-1.2.3
)
set(HASHES
    491655b45295033a4d4746e36791b01e0e137e3c0d03abe693939cd3345161617fdd3608c33f07a5e088b26104bc06fd9a98e496c93adfc20c403f8e92b396af
    045c892893c39ea8813c03db9b09355c0e664dafdfe5644f561b639591f18ff86545024f4a681f6dbd0689011a77af02e7d0b7452d1cfd827c8114747ea2ab82
    a8bd09d0355b986a9ac430ab66bd6237899a3d8c1e044c0688a78e4e2c8bc7610d72642c026544ad3a56811d44e34e9e5696699a070888afe8a425433609c01c
    0acaee0f0aedd70588276d3e0aa82441b0a2a216720b28e1cda8c1bc728e6feb445457dcdd7c8b685ed5e4308a6ae3a8ad6d695c07abb178e760210895847a86
    58c6dd789812c5010a4019ec731a21dac70c135fcf54701c82fca7b43842199d8eb41c3dec3926cd953d3e5ed14039384dc270e06de5922bc438f98c6d1132a1
    f95bbccb035a9316478a3ca454520276b403cd73211ebdbcf3e04ce2517398f2cf57c3c5c829c83d78219679de4f6705cb05b124fff990f0d5d0bbcf93ffb619
    9468161cb73a893f31ee937419c4ccbfe7c2b521295cbb95b1c64d930d117275f6568b4c176ca7f72e015d73bac63b0f530f4e3be31b28eb08045ebfd7fe010b
)

set(GEM_FILES "")
foreach(GEM HASH IN ZIP_LISTS GEMS HASHES)
    vcpkg_download_distfile(
        "${GEM}_FILE"
        URLS "https://rubygems.org/downloads/${GEM}.gem"
        SHA512 "${HASH}"
        FILENAME "${GEM}.gem"
    )
    list(APPEND GEM_FILES "${${GEM}_FILE}")
endforeach()

vcpkg_download_distfile(
    CEEDLING_LICENSE
    URLS "https://raw.githubusercontent.com/ThrowTheSwitch/Ceedling/v${VERSION}/license.txt"
    SHA512
        4c36594c33225e4153443e19f8c5e5ffbc9855311cb3285204f63de5eb0c037b93734d46d5d9b3a8e8b71997f5d15f20675fbb39fcc4f8cab001a26a094d1ae2
    FILENAME ceedling-${VERSION}-license.txt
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

# --local resolves only against the given files and the interpreter's own
# gems (rake/benchmark); --install-dir places everything into the port's
# private gem home without touching the vcpkg-tool-ruby tree
set(CEEDLING_GEM_HOME "${CURRENT_PACKAGES_DIR}/tools/ceedling")
foreach(GEM_FILE IN LISTS GEM_FILES)
    get_filename_component(GEM_LOGNAME "${GEM_FILE}" NAME_WE)
    vcpkg_execute_required_process(
        COMMAND
            "${CMAKE_COMMAND}"
            -E
            env
            "GEM_HOME=${CEEDLING_GEM_HOME}"
            # gem ships as gem.cmd on RubyInstaller, not gem.exe
            "${RUBY_DIR}/gem.cmd"
            install
            --local
            --no-document
            --ignore-dependencies
            --install-dir
            "${CEEDLING_GEM_HOME}"
            "${GEM_FILE}"
        WORKING_DIRECTORY "${CURRENT_BUILDTREES_DIR}"
        LOGNAME "gem-install-${GEM_LOGNAME}"
    )
endforeach()

configure_file("${CMAKE_CURRENT_LIST_DIR}/ceedling.bat.in" "${CURRENT_PACKAGES_DIR}/tools/ceedling/ceedling.bat" @ONLY)

# verify the exact invocation chain the launcher uses: GEM_HOME set to the
# private gem home, the interpreter running the gem's bin/ceedling script
# (GEM_PATH stays unset so the interpreter's own default gems stay visible)
vcpkg_execute_required_process(
    COMMAND
        "${CMAKE_COMMAND}"
        -E
        env
        "GEM_HOME=${CEEDLING_GEM_HOME}"
        "${RUBY}"
        "${CEEDLING_GEM_HOME}/bin/ceedling"
        version
    WORKING_DIRECTORY "${CURRENT_BUILDTREES_DIR}"
    LOGNAME "ceedling-version"
)

vcpkg_install_copyright(FILE_LIST "${CEEDLING_LICENSE}")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
