cmake_minimum_required(VERSION 3.16)
project(kwin-decoration-glassimperium VERSION 0.6.0 LANGUAGES CXX)

find_package(ECM 6.0.0 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
set(CMAKE_AUTOMOC ON)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)

find_package(Qt6 ${QT_MIN_VERSION} CONFIG REQUIRED COMPONENTS Core Gui)
find_package(KDecoration3 REQUIRED)
find_package(KF6CoreAddons REQUIRED)

set(glassimperium_SRCS src/glassdecoration.cpp src/glassbutton.cpp)

add_library(glassimperium MODULE ${glassimperium_SRCS})
target_link_libraries(glassimperium PRIVATE
    Qt6::Core Qt6::Gui
    KDecoration3::KDecoration
    KF6::CoreAddons)
set_target_properties(glassimperium PROPERTIES OUTPUT_NAME org.kde.glassimperium)

install(TARGETS glassimperium DESTINATION ${KDE_INSTALL_PLUGINDIR}/org.kde.kdecoration3)
