# The parent PS2Recomp build has already configured the public runtime targets.
if(NOT CMAKE_SYSTEM_NAME STREQUAL "iOS")
    message(FATAL_ERROR "Runtime Lab requires an iPhoneOS toolchain.")
endif()

add_executable(RuntimeLab MACOSX_BUNDLE main.m runtime_probe.cpp)
set_target_properties(RuntimeLab PROPERTIES
    CXX_STANDARD 20
    CXX_STANDARD_REQUIRED ON
    MACOSX_BUNDLE_INFO_PLIST "${CMAKE_CURRENT_SOURCE_DIR}/Info.plist"
    MACOSX_BUNDLE_GUI_IDENTIFIER "com.marcusevans.runtimelab"
    MACOSX_BUNDLE_BUNDLE_NAME "Runtime Lab"
    MACOSX_BUNDLE_BUNDLE_VERSION "1"
    MACOSX_BUNDLE_SHORT_VERSION_STRING "0.1"
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/products"
)
target_compile_options(RuntimeLab PRIVATE $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>)
target_link_options(RuntimeLab PRIVATE "-Wl,-dead_strip")
target_link_libraries(RuntimeLab PRIVATE ps2_runtime)

# Explicitly link the mobile frameworks used by UIKit, the runtime's audio
# backend and its SDL/GLES host. The static library's transitive SDL target
# also supplies its platform-specific link dependencies.
foreach(framework IN ITEMS UIKit Foundation CoreFoundation CoreGraphics
        QuartzCore OpenGLES AVFoundation AudioToolbox CoreAudio)
    find_library(RUNTIMELAB_${framework} NAMES ${framework} REQUIRED)
    target_link_libraries(RuntimeLab PRIVATE "${RUNTIMELAB_${framework}}")
endforeach()
