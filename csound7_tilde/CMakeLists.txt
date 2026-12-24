cmake_minimum_required(VERSION 3.15)
project(csound7_tilde C)

set(CMAKE_OSX_SYSROOT "")
set(CMAKE_MACOSX_RPATH 1)
set(CMAKE_MODULE_PATH ${CMAKE_MODULE_PATH} "${CMAKE_CURRENT_SOURCE_DIR}/cmake/Modules/")

if(APPLE)
  set(pdext ".pd_darwin")
elseif(WIN32)
  set(pdext ".dll")
else()
  set(pdext ".pd_linux")
endif()

set(PD_EXTENSION "${pdext}" CACHE STRING "External extension")
set(PD_FLOATSIZE 32 CACHE STRING "Float size of Pd (32 or 64)")
set(CSOUND_STATIC_LIB "/Users/alexandreporres/Desktop/git/csound-static/lib/libCsoundLib64.a" CACHE FILEPATH "Path to static libCsoundLib64.a")
set(CSOUND_STATIC_EXTRA_LIBS "" CACHE STRING "Extra libraries/frameworks needed by static libCsoundLib64.a")

if(PD_FLOATSIZE STREQUAL 64)
  add_definitions(-DPD_FLOATSIZE=64)
endif()

find_path(PD_HEADER_PATH m_pd.h HINTS "${CMAKE_CURRENT_SOURCE_DIR}/src")
if(NOT PD_HEADER_PATH)
  message(FATAL_ERROR "Pd header not found; pass -DPD_HEADER_PATH=...")
endif()

if(BUILD_STATIC_CSOUND)
  if(NOT EXISTS "${CSOUND_STATIC_LIB}")
    message(FATAL_ERROR "Static Csound library not found: ${CSOUND_STATIC_LIB}")
  endif()
  if(NOT CSOUND_INCLUDE_DIR)
    set(CSOUND_INCLUDE_DIR "/Users/alexandreporres/Desktop/git/csound/build/CsoundLib64.framework/Versions/7.0/Headers" CACHE PATH "Csound headers")
  endif()
  set(CSOUND_INCLUDE_DIRS "${CSOUND_INCLUDE_DIR}")
  set(CSOUND_LIBRARIES "${CSOUND_STATIC_LIB}")
else()
  find_package(Csound REQUIRED)
endif()

if(WIN32)
  set(pdname "csound7_tilde${PD_EXTENSION}")
  add_compile_definitions(_WIN32 __x86_64__)
else()
  set(pdname "csound7~${PD_EXTENSION}")
endif()

add_library(pdcsound MODULE src/csoundapi_tilde.c)
target_include_directories(pdcsound PRIVATE ${CSOUND_INCLUDE_DIRS} ${PD_HEADER_PATH})

set_target_properties(pdcsound PROPERTIES
  PREFIX ""
  SUFFIX ""
  OUTPUT_NAME "${pdname}"
)

if(APPLE)
  target_link_options(pdcsound PRIVATE -flat_namespace -undefined dynamic_lookup)
  if(BUILD_STATIC_CSOUND)
    target_link_options(pdcsound PRIVATE "-Wl,-force_load,${CSOUND_STATIC_LIB}")
    target_link_libraries(pdcsound PRIVATE
      /opt/homebrew/lib/libsndfile.dylib
      /opt/homebrew/lib/libsamplerate.dylib
      "-framework CoreFoundation"
      "-framework CoreAudio"
      "-framework AudioUnit"
      "-framework CoreMIDI"
      "-framework Accelerate"
      ${CSOUND_STATIC_EXTRA_LIBS}
    )
  else()
    target_link_libraries(pdcsound PRIVATE ${CSOUND_LIBRARIES})
  endif()
elseif(WIN32)
  target_link_libraries(pdcsound PRIVATE ${CSOUND_LIBRARIES})
  target_link_options(pdcsound PRIVATE -Wl,--allow-multiple-definition)
else()
  target_link_libraries(pdcsound PRIVATE ${CSOUND_LIBRARIES} pthread m)
endif()
