cmake_minimum_required(VERSION 3.15)
project(csound_pd C)

option(BUILD_FOR_CSOUND7 "build csound_pd for Csound7 (rather than Csound6)" ON)
option(BUILD_STATIC_CSOUND "link Csound statically instead of using CsoundLib64.framework" ON)

if(BUILD_FOR_CSOUND7)
  add_subdirectory(csound7_tilde)
else()
  add_subdirectory(csound6_tilde)
endif()
