cmake_minimum_required(VERSION 3.21)
project(CachyOSAutomount LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(Qt6 6.5 REQUIRED COMPONENTS Quick Qml QuickControls2)
qt_standard_project_setup(REQUIRES 6.5)
qt_add_executable(cachyos-automount main.cpp)
qt_add_qml_module(cachyos-automount URI CachyAutomount VERSION 1.0 QML_FILES Main.qml)
qt_add_resources(cachyos-automount "mount-helper"
  PREFIX "/cachyos-automount"
  FILES apply-mount.sh cachyos-logo.svg
)
target_link_libraries(cachyos-automount PRIVATE Qt6::Quick Qt6::Qml Qt6::QuickControls2)
install(TARGETS cachyos-automount RUNTIME DESTINATION bin)
install(FILES cachyos-automount.desktop DESTINATION share/applications)
install(FILES drive-mount.svg DESTINATION share/icons/hicolor/scalable/apps)
