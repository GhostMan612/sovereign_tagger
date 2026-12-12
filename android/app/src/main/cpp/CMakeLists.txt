# ============================================================
# As Above, So Below. As Within, So Without.
# The Future Dictates the Past and the Past is Always Present.
# ============================================================

cmake_minimum_required(VERSION 3.22.1)
project(sovereign_whistle CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

if (${ANDROID_ABI} STREQUAL "arm64-v8a")
    add_definitions(-DWHISTLE_ARM64_SUPPORTED=1)

    add_library(needle_static STATIC IMPORTED)
    set_target_properties(needle_static PROPERTIES
        IMPORTED_LOCATION "${CMAKE_CURRENT_SOURCE_DIR}/../jniLibs/arm64-v8a/libneedle.a"
    )

    add_library(sovereign_whistle SHARED sovereign_whistle.cpp)
    target_include_directories(sovereign_whistle PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}")
    target_link_libraries(sovereign_whistle PRIVATE needle_static log)
else()
    add_definitions(-DWHISTLE_ARM64_SUPPORTED=0)
    add_library(sovereign_whistle SHARED sovereign_whistle.cpp)
    target_include_directories(sovereign_whistle PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}")
    target_link_libraries(sovereign_whistle PRIVATE log)
endif()

target_compile_options(sovereign_whistle PRIVATE -fstack-protector-strong)
target_compile_options(sovereign_whistle PRIVATE $<$<NOT:$<CONFIG:Debug>>:-D_FORTIFY_SOURCE=2>)
target_link_options(sovereign_whistle PRIVATE -Wl,-z,relro -Wl,-z,now -Wl,-z,max-page-size=16384)

if (${ANDROID_ABI} STREQUAL "arm64-v8a")
    target_compile_options(sovereign_whistle PRIVATE -mbranch-protection=standard)
elseif (${ANDROID_ABI} STREQUAL "x86_64")
    target_compile_options(sovereign_whistle PRIVATE -fcf-protection=full)
endif()
