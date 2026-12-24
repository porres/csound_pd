if(BUILD_STATIC_CSOUND AND CSOUND_STATIC_LIB)
  set(CSOUND_FOUND TRUE)
  set(CSOUND_INCLUDE_DIRS "${CSOUND_INCLUDE_DIR}")
  set(CSOUND_LIBRARIES "${CSOUND_STATIC_LIB}")
  return()
endif()

if(APPLE)
  find_path(CSOUND_INCLUDE_DIR csound.h
    HINTS /Library/Frameworks/CsoundLib64.framework/Headers
          "$ENV{HOME}/Library/Frameworks/CsoundLib64.framework/Headers")
  find_library(CSOUND_LIBRARY NAMES CsoundLib64
    HINTS /Library/Frameworks/CsoundLib64.framework/
          "$ENV{HOME}/Library/Frameworks/CsoundLib64.framework")
else()
  find_path(CSOUND_INCLUDE_DIR csound.h PATH_SUFFIXES csound)
  find_library(CSOUND_LIBRARY NAMES csound64 csound)
endif()

include(FindPackageHandleStandardArgs)
find_package_handle_standard_args(CSOUND CSOUND_LIBRARY CSOUND_INCLUDE_DIR)
mark_as_advanced(CSOUND_INCLUDE_DIR CSOUND_LIBRARY)

set(CSOUND_INCLUDE_DIRS ${CSOUND_INCLUDE_DIR})
set(CSOUND_LIBRARIES ${CSOUND_LIBRARY})
