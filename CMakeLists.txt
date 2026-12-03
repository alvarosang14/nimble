cmake_minimum_required(VERSION 3.21)
project(Nimble VERSION 1.0.0 LANGUAGES C CXX)

if(NOT MSVC OR NOT CMAKE_SIZEOF_VOID_P EQUAL 8)
    message(FATAL_ERROR "Nimble solo compila en Windows x64 con MSVC (los SDKs H3D e Irisbond son DLLs MSVC x64).")
endif()

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
# Las DLLs de H3D usan el CRT dinámico de Release (/MD): usar siempre ese.
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreadedDLL")

option(NIMBLE_CONSOLE "Ventana de consola con los logs (std::cout)" OFF)

# --- Dependencias ------------------------------------------------------------
# Qt: precompilado en C:\Qt (DLLs). OpenCV y yaml-cpp: Conan, estáticos.
find_package(Qt6 REQUIRED COMPONENTS Core Gui Widgets OpenGL OpenGLWidgets Network)
find_package(OpenCV REQUIRED)
find_package(yaml-cpp REQUIRED)

# SDKs propietarios (solo existen como DLL): third_party/
set(TP "${CMAKE_CURRENT_SOURCE_DIR}/third_party")

function(import_dll name lib dll)
    add_library(${name} SHARED IMPORTED)
    set_target_properties(${name} PROPERTIES IMPORTED_IMPLIB "${lib}" IMPORTED_LOCATION "${dll}")
endfunction()

import_dll(hapi     "${TP}/h3d/lib/HAPI_vc16.lib"    "${TP}/h3d/bin/HAPI_vc16.dll")
import_dll(h3dutil  "${TP}/h3d/lib/H3DUtil_vc16.lib" "${TP}/h3d/bin/H3DUtil_vc16.dll")
import_dll(pthread  "${TP}/h3d/lib/pthreadVC2.lib"   "${TP}/h3d/bin/pthreadVC2.dll")
import_dll(irisbond "${TP}/irisbond/lib/IrisbondHiruAPI.lib" "${TP}/irisbond/bin/IrisbondHiruAPI.dll")

# Todas las DLLs que tienen que ir junto a Nimble.exe
file(GLOB SDK_DLLS "${TP}/h3d/bin/*.dll" "${TP}/irisbond/bin/*.dll")

# --- Ejecutable --------------------------------------------------------------
file(GLOB SOURCES CONFIGURE_DEPENDS src/*.cpp src/*.c inc/*.h)   # .h para que AUTOMOC vea Q_OBJECT
add_executable(nimble ${SOURCES} resources/nimble.rc)
set_target_properties(nimble PROPERTIES OUTPUT_NAME Nimble)
if(NOT NIMBLE_CONSOLE)
    set_target_properties(nimble PROPERTIES WIN32_EXECUTABLE ON)   # sin consola
endif()

target_include_directories(nimble PRIVATE
    inc "${TP}/h3d/include" "${TP}/h3d/include/pthread" "${TP}/irisbond/include")

target_compile_definitions(nimble PRIVATE
    WIN32 NOMINMAX _USE_MATH_DEFINES _CRT_SECURE_NO_WARNINGS
    YAML_CPP_STATIC_DEFINE
    _HAS_AUTO_PTR_ETC=1     # las cabeceras de H3D usan std::auto_ptr
    HAVE_STRUCT_TIMESPEC)   # pthread: no redefinir timespec

# /FIWindows.h: varias cabeceras hacen "using namespace std;" y el 'byte' de
# Windows chocaría con std::byte si <Windows.h> se incluye después.
target_compile_options(nimble PRIVATE /utf-8 /MP /bigobj /FIWindows.h)

target_link_libraries(nimble PRIVATE
    Qt6::Core Qt6::Gui Qt6::Widgets Qt6::OpenGL Qt6::OpenGLWidgets Qt6::Network
    opencv_core opencv_imgproc opencv_imgcodecs
    yaml-cpp::yaml-cpp
    hapi h3dutil pthread opengl32 glu32
    irisbond)

# Para poder ejecutar desde build\Release (F5 en Visual Studio)
add_custom_command(TARGET nimble POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different ${SDK_DLLS} $<TARGET_FILE_DIR:nimble>
    COMMAND ${CMAKE_COMMAND} -E copy_directory ${CMAKE_SOURCE_DIR}/patterns $<TARGET_FILE_DIR:nimble>/patterns)

# --- Install: lo que empaqueta el instalador (build\dist) --------------------
install(TARGETS nimble RUNTIME DESTINATION .)
install(FILES ${SDK_DLLS} resources/nimbleLogo.ico DESTINATION .)
install(DIRECTORY patterns/ DESTINATION patterns)

# Runtime de MSVC junto al exe (vcomp140.dll lo necesita FreeImage.dll)
set(CMAKE_INSTALL_SYSTEM_RUNTIME_DESTINATION .)
set(CMAKE_INSTALL_OPENMP_LIBRARIES TRUE)
include(InstallRequiredSystemLibraries)

# DLLs y plugins de Qt
find_program(WINDEPLOYQT windeployqt HINTS "${Qt6_DIR}/../../../bin" REQUIRED)
install(CODE "execute_process(COMMAND \"${WINDEPLOYQT}\" --release --no-translations --no-system-d3d-compiler \"\${CMAKE_INSTALL_PREFIX}/Nimble.exe\")")
