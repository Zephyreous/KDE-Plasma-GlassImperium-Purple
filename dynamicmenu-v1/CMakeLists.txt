# DynamicMenu v1: barra de tareas independiente de Plasma (proceso propio con layer-shell).
cmake_minimum_required(VERSION 3.16)
project(dynamicmenu VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.7 REQUIRED COMPONENTS Core DBus Gui Qml Quick)
find_package(KF6GlobalAccel REQUIRED)
find_package(KF6WindowSystem REQUIRED)

qt_standard_project_setup(REQUIRES 6.7)

qt_add_executable(dynamicmenu src/main.cpp src/traybridge.cpp src/traybridge.h src/barmask.cpp src/barmask.h
    src/appmodel.cpp src/appmodel.h src/shortcut.cpp src/shortcut.h src/blurhelper.cpp src/blurhelper.h)

qt_add_qml_module(dynamicmenu
    URI org.glassimperium.dock
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/Island.qml
        qml/AppButton.qml
        qml/BarMenu.qml
        qml/BarMenuItem.qml
        qml/Launcher.qml qml/CalendarPopup.qml
        qml/Backdrop.qml
        qml/GlassSurface.qml
    RESOURCES
        qml/Timing.js
        qml/shaders/glass.frag.qsb
        qml/assets/ribbon_loop.webm
)

target_link_libraries(dynamicmenu PRIVATE Qt6::Core Qt6::DBus Qt6::Gui Qt6::Qml Qt6::Quick KF6::GlobalAccel KF6::WindowSystem)

install(TARGETS dynamicmenu RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
