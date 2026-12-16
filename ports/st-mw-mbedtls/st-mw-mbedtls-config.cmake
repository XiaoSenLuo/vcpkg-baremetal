# find_package(st-mw-mbedtls) wrapper: the upstream config keeps its
# MbedTLS* file names; the hyphenated lowercase name is distinct from them
# on both case-sensitive and case-insensitive filesystems.
include("${CMAKE_CURRENT_LIST_DIR}/MbedTLSConfig.cmake")
