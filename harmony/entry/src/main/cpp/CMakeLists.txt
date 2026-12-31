cmake_minimum_required(VERSION 3.5.0)
project(entry)

set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})
include_directories(${NATIVERENDER_ROOT_PATH})

add_library(entry SHARED napi_init.cpp)
target_link_libraries(entry PUBLIC libace_napi.z.so)

if(DEFINED OHOS_ARCH)
  set(CLOSE_READING_ABI "${OHOS_ARCH}")
elseif(DEFINED CMAKE_OHOS_ARCH_ABI)
  set(CLOSE_READING_ABI "${CMAKE_OHOS_ARCH_ABI}")
else()
  set(CLOSE_READING_ABI "arm64-v8a")
endif()

set(RUST_STATIC_LIB "${NATIVERENDER_ROOT_PATH}/../libs/${CLOSE_READING_ABI}/libclose_reading.a")
if(NOT EXISTS "${RUST_STATIC_LIB}")
  message(FATAL_ERROR "Missing ${RUST_STATIC_LIB}. Run scripts/build-hap.sh so the Rust core is built for this ABI first.")
endif()

target_link_libraries(entry PUBLIC "${RUST_STATIC_LIB}" c++_shared dl m pthread)
