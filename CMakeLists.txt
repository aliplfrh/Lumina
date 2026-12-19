cmake_minimum_required(VERSION 3.24)
project(Lumina VERSION 0.1.4 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
enable_testing()

find_package(Qt6 6.7 REQUIRED COMPONENTS Core Gui Network OpenGL Quick QuickControls2 Test)
qt_standard_project_setup(REQUIRES 6.7)

set(MPV_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/third_party/mpv" CACHE PATH "libmpv SDK")
add_library(mpv SHARED IMPORTED)
set_target_properties(mpv PROPERTIES
    IMPORTED_LOCATION "${MPV_ROOT}/libmpv-2.dll"
    IMPORTED_IMPLIB "${MPV_ROOT}/mpv.lib"
    INTERFACE_INCLUDE_DIRECTORIES "${MPV_ROOT}/include")

add_library(lumina_spike_core STATIC
    src/core/MpvController.cpp src/core/MpvController.h
    src/core/PlayerState.cpp src/core/PlayerState.h
    src/core/Preferences.cpp src/core/Preferences.h
    src/core/UpdateChecker.cpp src/core/UpdateChecker.h)
target_include_directories(lumina_spike_core PUBLIC src)
target_link_libraries(lumina_spike_core PUBLIC Qt6::Core Qt6::Network mpv PRIVATE Qt6::Gui)

qt_add_executable(lumina-spike
    src/app/main.cpp
    src/app/AppInfo.cpp src/app/AppInfo.h
    src/app/Associations.cpp src/app/Associations.h
    src/app/FileAssociations.cpp src/app/FileAssociations.h
    src/app/SingleInstance.cpp src/app/SingleInstance.h
    src/app/WindowChrome.cpp src/app/WindowChrome.h
    src/app/ResizeGeometry.h
    src/core/MpvRenderItem.cpp src/core/MpvRenderItem.h
    src/resources/lumina.rc
    src/resources/qml.qrc)
target_link_libraries(lumina-spike PRIVATE lumina_spike_core
    Qt6::Gui Qt6::Network Qt6::OpenGL Qt6::Quick Qt6::QuickControls2)
set_target_properties(lumina-spike PROPERTIES OUTPUT_NAME Lumina WIN32_EXECUTABLE TRUE)
if(WIN32)
    target_link_libraries(lumina-spike PRIVATE dwmapi)
endif()

qt_add_executable(lumina-preview
    src/app/preview.cpp
    src/app/AppInfo.cpp src/app/AppInfo.h
    src/app/FileAssociations.cpp src/app/FileAssociations.h
    src/app/WindowChrome.cpp src/app/WindowChrome.h
    src/core/MpvRenderItem.cpp src/core/MpvRenderItem.h
    src/resources/qml.qrc)
target_link_libraries(lumina-preview PRIVATE lumina_spike_core
    Qt6::Gui Qt6::OpenGL Qt6::Quick Qt6::QuickControls2)
set_target_properties(lumina-preview PROPERTIES OUTPUT_NAME LuminaPreview WIN32_EXECUTABLE FALSE)
if(WIN32)
    target_link_libraries(lumina-preview PRIVATE dwmapi)
endif()

qt_add_executable(tst_mpvcontroller tests/tst_mpvcontroller.cpp)
set_target_properties(tst_mpvcontroller PROPERTIES WIN32_EXECUTABLE FALSE)
target_link_libraries(tst_mpvcontroller PRIVATE lumina_spike_core Qt6::Test)
target_compile_definitions(tst_mpvcontroller PRIVATE
    LUMINA_TEST_CLIP="${CMAKE_CURRENT_SOURCE_DIR}/tests/media/test-60fps.mp4")
add_test(NAME mpv-controller COMMAND tst_mpvcontroller
    -o "${CMAKE_CURRENT_BINARY_DIR}/controller-results.xml,junitxml" -o -,txt)
set_tests_properties(mpv-controller PROPERTIES TIMEOUT 45)

qt_add_executable(tst_resizegeometry tests/tst_resizegeometry.cpp)
set_target_properties(tst_resizegeometry PROPERTIES WIN32_EXECUTABLE FALSE)
target_include_directories(tst_resizegeometry PRIVATE src)
target_link_libraries(tst_resizegeometry PRIVATE Qt6::Test)
add_test(NAME resize-geometry COMMAND tst_resizegeometry -o -,txt)
set_tests_properties(resize-geometry PROPERTIES TIMEOUT 20)

qt_add_executable(tst_preferences tests/tst_preferences.cpp)
set_target_properties(tst_preferences PROPERTIES WIN32_EXECUTABLE FALSE)
target_link_libraries(tst_preferences PRIVATE lumina_spike_core Qt6::Test)
add_test(NAME preferences COMMAND tst_preferences -o -,txt)
set_tests_properties(preferences PROPERTIES TIMEOUT 30)

qt_add_executable(tst_system
    tests/tst_system.cpp
    src/app/AppInfo.cpp src/app/AppInfo.h
    src/app/FileAssociations.cpp src/app/FileAssociations.h
    src/app/SingleInstance.cpp src/app/SingleInstance.h
    src/resources/qml.qrc)
set_target_properties(tst_system PROPERTIES WIN32_EXECUTABLE FALSE)
target_include_directories(tst_system PRIVATE src)
target_link_libraries(tst_system PRIVATE lumina_spike_core Qt6::Gui Qt6::Network Qt6::Test)
add_test(NAME system-features COMMAND tst_system -o -,txt)
set_tests_properties(system-features PROPERTIES TIMEOUT 30)

foreach(target lumina_spike_core lumina-spike lumina-preview tst_mpvcontroller tst_resizegeometry tst_preferences tst_system)
    if(MSVC)
        target_compile_options(${target} PRIVATE /W4 /permissive- /utf-8)
    endif()
endforeach()
add_custom_command(TARGET lumina-spike POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "${MPV_ROOT}/libmpv-2.dll" "$<TARGET_FILE_DIR:lumina-spike>"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "$<TARGET_FILE:lumina-spike>" "$<TARGET_FILE_DIR:lumina-spike>/lumina-spike.exe")
