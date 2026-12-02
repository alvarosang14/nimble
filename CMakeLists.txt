cmake_minimum_required(VERSION 3.21)

project(Nimble VERSION 1.0.0 LANGUAGES C CXX)

if(NOT WIN32 OR NOT MSVC OR NOT CMAKE_SIZEOF_VOID_P EQUAL 8)
    message(FATAL_ERROR "Nimble only builds on Windows x64 with MSVC (the H3D and Irisbond SDKs are MSVC x64 DLLs).")
endif()

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

# HAPI/H3DUtil are prebuilt Release DLLs with the dynamic CRT (/MD).
# A Debug build (/MDd) would mix CRTs and crash, so we always use the release runtime.
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreadedDLL")

option(NIMBLE_CONSOLE "Show a console window with the application log (std::cout)" OFF)

# -----------------------------------------------------------------------------
# Open-source dependencies (Conan, linked statically into the .exe)
# -----------------------------------------------------------------------------
find_package(Qt6 REQUIRED COMPONENTS Core Gui Widgets OpenGL OpenGLWidgets Network)
# AUTOMOC detects the Qt version through these variables; Conan's CMakeDeps may not set them.
if(NOT DEFINED Qt6Core_VERSION_MAJOR)
    set(Qt6Core_VERSION_MAJOR 6)
    string(REGEX MATCH "^6\\.([0-9]+)" _qtv "${Qt6_VERSION}")
    set(Qt6Core_VERSION_MINOR "${CMAKE_MATCH_1}")
endif()
find_package(OpenCV REQUIRED)
find_package(yaml-cpp REQUIRED)
if(TARGET opencv_imgcodecs)
    set(NIMBLE_OPENCV_LIBS opencv_core opencv_imgproc opencv_imgcodecs)
else()
    set(NIMBLE_OPENCV_LIBS ${OpenCV_LIBS})
endif()

# -----------------------------------------------------------------------------
# Proprietary SDKs that only exist as DLLs (vendored in third_party/)
# -----------------------------------------------------------------------------
set(TP "${CMAKE_CURRENT_SOURCE_DIR}/third_party")

function(nimble_import_dll name implib dll)
    add_library(${name} SHARED IMPORTED GLOBAL)
    set_target_properties(${name} PROPERTIES
        IMPORTED_IMPLIB   "${implib}"
        IMPORTED_LOCATION "${dll}")
endfunction()

nimble_import_dll(h3d::hapi    "${TP}/h3d/lib/HAPI_vc16.lib"    "${TP}/h3d/bin/HAPI_vc16.dll")
nimble_import_dll(h3d::h3dutil "${TP}/h3d/lib/H3DUtil_vc16.lib" "${TP}/h3d/bin/H3DUtil_vc16.dll")
nimble_import_dll(h3d::pthread "${TP}/h3d/lib/pthreadVC2.lib"   "${TP}/h3d/bin/pthreadVC2.dll")
target_include_directories(h3d::hapi INTERFACE "${TP}/h3d/include" "${TP}/h3d/include/pthread")
target_link_libraries(h3d::hapi INTERFACE h3d::h3dutil h3d::pthread opengl32 glu32)
target_compile_definitions(h3d::hapi INTERFACE
    _HAS_AUTO_PTR_ETC=1      # H3D headers still use std::auto_ptr
    HAVE_STRUCT_TIMESPEC)    # avoid redefining timespec (UCRT already has it)

nimble_import_dll(irisbond::hiru "${TP}/irisbond/lib/IrisbondHiruAPI.lib" "${TP}/irisbond/bin/IrisbondHiruAPI.dll")
target_include_directories(irisbond::hiru INTERFACE "${TP}/irisbond/include")

# Every DLL that has to sit next to nimble.exe (direct + transitive deps of the SDKs)
file(GLOB NIMBLE_RUNTIME_DLLS "${TP}/h3d/bin/*.dll" "${TP}/irisbond/bin/*.dll")

# -----------------------------------------------------------------------------
# Executable
# -----------------------------------------------------------------------------
file(GLOB NIMBLE_SOURCES CONFIGURE_DEPENDS "src/*.cpp" "src/*.c")
file(GLOB NIMBLE_HEADERS CONFIGURE_DEPENDS "inc/*.h")   # listed so AUTOMOC sees Q_OBJECT headers

add_executable(nimble ${NIMBLE_SOURCES} ${NIMBLE_HEADERS} resources/nimble.rc)
set_target_properties(nimble PROPERTIES OUTPUT_NAME "Nimble")
if(NOT NIMBLE_CONSOLE)
    set_target_properties(nimble PROPERTIES WIN32_EXECUTABLE ON)
    if(TARGET Qt6::EntryPointPrivate)
        target_link_libraries(nimble PRIVATE Qt6::EntryPointPrivate)
    elseif(TARGET Qt6::EntryPoint)
        target_link_libraries(nimble PRIVATE Qt6::EntryPoint)
    else()
        # Conan's Qt may not expose the WinMain shim: keep main() as entry point.
        target_link_options(nimble PRIVATE "/ENTRY:mainCRTStartup")
    endif()
endif()

target_include_directories(nimble PRIVATE inc)
target_compile_definitions(nimble PRIVATE
    WIN32 NOMINMAX _USE_MATH_DEFINES _CRT_SECURE_NO_WARNINGS
    YAML_CPP_STATIC_DEFINE)
target_compile_options(nimble PRIVATE /utf-8 /MP /bigobj)

target_link_libraries(nimble PRIVATE
    Qt6::Core Qt6::Gui Qt6::Widgets Qt6::OpenGL Qt6::OpenGLWidgets Qt6::Network
    ${NIMBLE_OPENCV_LIBS}
    yaml-cpp::yaml-cpp
    h3d::hapi
    irisbond::hiru)

# Static Qt: the platform (and style) plugins have to be linked and imported.
if(TARGET Qt6::QWindowsIntegrationPlugin)
    target_link_libraries(nimble PRIVATE Qt6::QWindowsIntegrationPlugin)
    target_compile_definitions(nimble PRIVATE NIMBLE_QT_STATIC)
    if(TARGET Qt6::QModernWindowsStylePlugin)
        target_link_libraries(nimble PRIVATE Qt6::QModernWindowsStylePlugin)
        target_compile_definitions(nimble PRIVATE NIMBLE_QT_STYLE_PLUGIN=QModernWindowsStylePlugin)
    endif()
    set(NIMBLE_QT_IS_STATIC ON)
else()
    set(NIMBLE_QT_IS_STATIC OFF)
endif()
message(STATUS "Nimble: static Qt = ${NIMBLE_QT_IS_STATIC}")

# Make the build folder directly runnable (F5 in Visual Studio / VS Code)
add_custom_command(TARGET nimble POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different ${NIMBLE_RUNTIME_DLLS} "$<TARGET_FILE_DIR:nimble>"
    COMMAND ${CMAKE_COMMAND} -E copy_directory "${CMAKE_CURRENT_SOURCE_DIR}/patterns" "$<TARGET_FILE_DIR:nimble>/patterns"
    COMMENT "Copying SDK DLLs and patterns next to Nimble.exe")

# -----------------------------------------------------------------------------
# Install = the folder that the installer packages (cmake --install → dist/)
# -----------------------------------------------------------------------------
install(TARGETS nimble RUNTIME DESTINATION .)
install(FILES ${NIMBLE_RUNTIME_DLLS} DESTINATION .)
install(DIRECTORY patterns/ DESTINATION patterns)
install(FILES resources/nimbleLogo.ico DESTINATION .)

# MSVC runtime copied app-local (msvcp140, vcruntime140(_1), concrt140, vcomp140)
set(CMAKE_INSTALL_SYSTEM_RUNTIME_DESTINATION .)
set(CMAKE_INSTALL_OPENMP_LIBRARIES TRUE)   # vcomp140.dll, needed by FreeImage.dll
include(InstallRequiredSystemLibraries)

if(NOT NIMBLE_QT_IS_STATIC)
    # Shared Qt fallback: let windeployqt copy Qt DLLs and plugins.
    find_program(WINDEPLOYQT windeployqt HINTS "${Qt6_DIR}/../../../bin" "${QT_HOST_PATH}/bin")
    if(WINDEPLOYQT)
        install(CODE "execute_process(COMMAND \"${WINDEPLOYQT}\" --release --no-translations --no-system-d3d-compiler \"\${CMAKE_INSTALL_PREFIX}/Nimble.exe\")")
    else()
        message(WARNING "Qt is shared but windeployqt was not found: Qt DLLs will not be installed.")
    endif()
endif()
