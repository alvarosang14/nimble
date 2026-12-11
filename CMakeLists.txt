cmake_minimum_required(VERSION 3.21)
project(Nimble VERSION 1.0.0 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_AUTOMOC ON)
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreadedDLL")
set(CMAKE_INSTALL_PREFIX ${CMAKE_SOURCE_DIR}/build/dist CACHE PATH "" FORCE)
list(APPEND CMAKE_PREFIX_PATH C:/Qt/6.8.3/msvc2022_64)

find_package(Qt6 REQUIRED COMPONENTS Widgets OpenGLWidgets Network)
find_package(OpenCV REQUIRED)
find_package(yaml-cpp REQUIRED)
find_program(WINDEPLOYQT windeployqt HINTS ${QT6_INSTALL_PREFIX}/bin REQUIRED)

set(TP ${CMAKE_SOURCE_DIR}/third_party)
file(GLOB SDK_DLLS ${TP}/h3d/bin/*.dll ${TP}/irisbond/bin/*.dll)

# Hay que instalar el sdk para desarrollo
find_file(HD_DLL hd.dll NO_DEFAULT_PATH PATHS
    "$ENV{OH_SDK_BASE}/lib/x64/Release"
    "$ENV{OH_SDK_BASE}/utilities/lib/x64/Release"
    "C:/Program Files/3D Systems/Touch Device Drivers/OpenHaptics_Demos/HapticDemo/HapticDemo_Data/Plugins/x86_64")
if(HD_DLL)
    message(STATUS "hd.dll: ${HD_DLL}")
    list(APPEND SDK_DLLS ${HD_DLL})
else()
    message(WARNING "No se encontró hd.dll: instala el Touch Device Driver o Nimble no detectará el háptico")
endif()

# --- Executable ---------------------------------------------------------------
file(GLOB_RECURSE SOURCES CONFIGURE_DEPENDS src/*.cpp src/*.c src/*.h)

add_executable(nimble ${SOURCES} resources/nimble.rc)
set_target_properties(nimble PROPERTIES OUTPUT_NAME Nimble WIN32_EXECUTABLE ON)

target_include_directories(nimble PRIVATE
    ${CMAKE_SOURCE_DIR}/src
    ${TP}/h3d/include
    ${TP}/h3d/include/pthread
    ${TP}/irisbond/include)

target_link_directories(nimble PRIVATE ${TP}/h3d/lib ${TP}/irisbond/lib)

target_compile_definitions(nimble PRIVATE
    WIN32 NOMINMAX _USE_MATH_DEFINES _CRT_SECURE_NO_WARNINGS
    YAML_CPP_STATIC_DEFINE
    _HAS_AUTO_PTR_ETC=1
    HAVE_STRUCT_TIMESPEC)

target_compile_options(nimble PRIVATE /utf-8 /MP /bigobj /FIWindows.h)

target_link_libraries(nimble PRIVATE
    Qt6::Widgets Qt6::OpenGLWidgets Qt6::Network
    opencv_core opencv_imgproc opencv_imgcodecs
    yaml-cpp::yaml-cpp
    HAPI_vc16 H3DUtil_vc16 pthreadVC2 IrisbondHiruAPI
    opengl32 glu32)

# --- Install (build\dist, lo que empaqueta el instalador) ----------------------
install(TARGETS nimble RUNTIME DESTINATION .)
install(FILES ${SDK_DLLS} resources/nimbleLogo.ico DESTINATION .)
install(DIRECTORY resources/patterns/ DESTINATION patterns)
install(CODE "execute_process(COMMAND \"${WINDEPLOYQT}\" --release --no-translations \"\${CMAKE_INSTALL_PREFIX}/Nimble.exe\")")
