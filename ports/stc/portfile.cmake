# STC builds with upstream meson; the port only disables the tests / examples
# / checkscoped subprojects and drops the installed docs tree — consumption is
# via pkg-config. 0001 backports the cregex _bldcclass declaration fix from
# upstream aca26224 (issue #178): on targets where int32_t is long
# (arm-none-eabi/newlib) the `static int` forward declaration conflicts with
# the `_Token`-returning definition. 0002 adds the pkgconfig.generate() call
# v5.0 lacks (same patch as the official vcpkg port; drop when v6 is out).
#
# The picolibc feature adds no build option of its own: vcpkg's meson wrapper
# injects -I<installed>/include, so once picolibc is in the tree libstc.a
# compiles against picolibc's headers (its ctype macros expand to direct
# _ctype_b table references). The feature only makes picolibc a dependency so
# the resolver installs it first; the consumer contract lives in `usage`.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO stclib/STC
    REF 0ccf9c3d6e114d99fc698a0200b7ecec995d5ad2 # v5.0
    SHA512
        812d6021182a0cdf8413734e8de089a22cbd0e4366edf435702b15a677d3de7b255fcf14e1d7e04930c0e1e791fe8f9a75f1e19a8c2f3027bc2f57a03e04949a
    HEAD_REF master
    PATCHES patches/0001-cregex-fix-int32-long.patch patches/0002-add-pkg-conf.patch
)
set(_stc_options)

if(DEFINED ARM_NONE_EABI_CPU OR DEFINED ENV{ARM_NONE_EABI_CPU})
    # b_staticpic (not b_static_pic): -fPIC moves const tables with
    # pointers into .data.rel.ro, which consumer linker scripts for
    # bare-metal do not copy/relocate — regex/utf8 tables would read as
    # zeros at runtime
    list(APPEND _stc_options "-Db_staticpic=false")

    # Meson >=1.11 parses prefix with the target system's path rules and rejects
    # Windows drive-letter prefixes when cross-building for the bare-metal
    # 'generic' host (upstream #7577 by design; #15716 closed not-planned, #15974
    # resolved via DESTDIR). The in-thread workaround (#15716) is the Windows
    # extended-path form '//?/E:/...', which is also absolute under POSIX rules.
    # The wrapper's own --prefix lands earlier in the command line and meson
    # honors the last duplicate, so the override rides the wrapper's
    # VCPKG_MESON_CONFIGURE_OPTIONS hooks and the tool port's meson 1.12.1 works
    # unpinned.
    set(VCPKG_MESON_CONFIGURE_OPTIONS "--prefix" "//?/${CURRENT_PACKAGES_DIR}")
    set(VCPKG_MESON_CONFIGURE_OPTIONS_DEBUG "--prefix" "//?/${CURRENT_PACKAGES_DIR}/debug")
endif()

vcpkg_configure_meson(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS -Dtests=disabled -Dexamples=disabled -Dcheckscoped=disabled ${_stc_options}
)

vcpkg_install_meson()

vcpkg_fixup_pkgconfig()

# upstream installs its docs/ tree into share/doc/stc; not package content
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/share/doc" "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
