find_package(Qt${QT_VERSION_MAJOR} ${QT_MIN_VERSION} REQUIRED COMPONENTS Core Network DBus Sql Xml Positioning)
find_package(Boost REQUIRED)
find_package(PkgConfig REQUIRED)

pkg_check_modules(MICROHTTPD REQUIRED IMPORTED_TARGET libmicrohttpd)
pkg_check_modules(POSTAL REQUIRED IMPORTED_TARGET libpostal)
pkg_check_modules(MARISA REQUIRED IMPORTED_TARGET marisa)
pkg_check_modules(KYOTOCABINET REQUIRED IMPORTED_TARGET kyotocabinet)
pkg_check_modules(ZLIB REQUIRED IMPORTED_TARGET zlib)
pkg_check_modules(SQLITE3 REQUIRED IMPORTED_TARGET sqlite3)

add_executable(${APP_NAME}
  ${SERVER_SOURCES}
  ${SERVER_HEADERS}
  ${UHTTP_SOURCES}
  ${UHTTP_HEADERS}
  ${GEOCODER_NLP_SOURCES}
  ${GEOCODER_NLP_HEADERS})

target_include_directories(${APP_NAME} PRIVATE
  ${Boost_INCLUDE_DIRS}
  ${CMAKE_CURRENT_SOURCE_DIR}/src/uhttp
  ${CMAKE_CURRENT_SOURCE_DIR}/src/geocoder-nlp/src
  ${CMAKE_CURRENT_SOURCE_DIR}/src/geocoder-nlp/thirdparty/sqlite3pp/headeronly_src)

target_compile_definitions(${APP_NAME} PRIVATE
  APP_NAME=\"${APP_NAME}\"
  APP_VERSION=\"${APP_VERSION}\"
  DEFAULT_DATA_PREFIX=\"${SCOUT_RUNTIME_DATADIR}/\"
  SERVER_EXE=\"${SCOUT_RUNTIME_BINDIR}/${APP_NAME}\"
  GEOCODERNLP_ALIASFILE=\"${SCOUT_RUNTIME_DATADIR}/data/geocoder-npl-tag-aliases.json\"
  MAPBOXGL_STYLEDIR=\"${SCOUT_RUNTIME_DATADIR}/styles/mapboxgl\"
  ${SCOUT_COMMON_COMPILE_DEFINITIONS})

if(FLAVOR STREQUAL "silica")
  target_compile_definitions(${APP_NAME} PRIVATE
    IS_SAILFISH_OS
    TRANSLATION_FOLDER=\"${CMAKE_INSTALL_FULL_DATAROOTDIR}/${APP_NAME}/translations\")
  set_target_properties(${APP_NAME} PROPERTIES
    INSTALL_RPATH "${CMAKE_INSTALL_FULL_DATAROOTDIR}/${APP_NAME}/lib")
elseif(FLAVOR STREQUAL "kirigami" OR FLAVOR STREQUAL "kirigami6" OR FLAVOR STREQUAL "qtcontrols" OR FLAVOR STREQUAL "qtcontrols6")
  target_compile_definitions(${APP_NAME} PRIVATE
    IS_QTCONTROLS_QT
    TRANSLATION_FOLDER=\":/i18n\")
else()
  target_compile_definitions(${APP_NAME} PRIVATE
    IS_QTCONTROLS_QT
    DEFAULT_FALLBACK_STYLE=\"suru\"
    TRANSLATION_FOLDER=\"./translations\")
  if(FLAVOR STREQUAL "uuitk")
    target_compile_definitions(${APP_NAME} PRIVATE IS_UUITK)
  else()
    target_compile_definitions(${APP_NAME} PRIVATE IS_LOMIRI)
  endif()
endif()

target_link_libraries(${APP_NAME} PRIVATE
  Qt${QT_VERSION_MAJOR}::Core
  Qt${QT_VERSION_MAJOR}::Network
  Qt${QT_VERSION_MAJOR}::DBus
  Qt${QT_VERSION_MAJOR}::Sql
  Qt${QT_VERSION_MAJOR}::Xml
  Qt${QT_VERSION_MAJOR}::Positioning
  PkgConfig::MICROHTTPD
  PkgConfig::POSTAL
  PkgConfig::MARISA
  PkgConfig::KYOTOCABINET
  PkgConfig::ZLIB
  PkgConfig::SQLITE3)

if(WITH_VALHALLA)
  pkg_check_modules(VALHALLA REQUIRED IMPORTED_TARGET libvalhalla)
  if(NOT VALHALLA_VERSION MATCHES "^[0-9]+\\.[0-9]+\\.[0-9]+$")
    message(FATAL_ERROR
      "Cannot select a Valhalla configuration: libvalhalla.pc reports version '${VALHALLA_VERSION}', expected MAJOR.MINOR.PATCH")
  endif()

  # Match the most recent template whose minimum version does not exceed the
  # target library version.
  set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
    "${PROJECT_SOURCE_DIR}/data")
  file(GLOB valhalla_templates "${PROJECT_SOURCE_DIR}/data/valhalla.json-*")
  set(valhalla_template "")
  set(valhalla_template_version "")
  foreach(template ${valhalla_templates})
    get_filename_component(template_name "${template}" NAME)
    if(template_name MATCHES "^valhalla\\.json-((0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*))$")
      set(candidate_version "${CMAKE_MATCH_1}")
      if(candidate_version VERSION_LESS_EQUAL VALHALLA_VERSION AND
          (NOT valhalla_template OR candidate_version VERSION_GREATER valhalla_template_version))
        set(valhalla_template "${template}")
        set(valhalla_template_version "${candidate_version}")
      endif()
    endif()
  endforeach()
  if(NOT valhalla_template)
    message(FATAL_ERROR
      "No Valhalla configuration template found for libvalhalla ${VALHALLA_VERSION}")
  endif()
  message(STATUS "  Valhalla ${VALHALLA_VERSION} configuration: ${valhalla_template}")

  target_compile_features(${APP_NAME} PRIVATE cxx_std_20)
  target_compile_definitions(${APP_NAME} PRIVATE
    USE_VALHALLA
    VALHALLA_CONFIG_TEMPLATE=\"${SCOUT_RUNTIME_DATADIR}/data/valhalla.json\")
  target_link_libraries(${APP_NAME} PRIVATE PkgConfig::VALHALLA)
  install(FILES "${valhalla_template}"
    DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/${APP_NAME}/data
    RENAME valhalla.json)
endif()

if(WITH_CURL)
  pkg_check_modules(CURL REQUIRED IMPORTED_TARGET libcurl)
  target_compile_definitions(${APP_NAME} PRIVATE USE_LIBCURL)
  target_link_libraries(${APP_NAME} PRIVATE PkgConfig::CURL)
endif()

if(WITH_SYSTEMD)
  pkg_check_modules(SYSTEMD REQUIRED IMPORTED_TARGET libsystemd)
  target_compile_definitions(${APP_NAME} PRIVATE USE_SYSTEMD)
  target_link_libraries(${APP_NAME} PRIVATE PkgConfig::SYSTEMD)
endif()

install(TARGETS ${APP_NAME} RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(DIRECTORY ${PROJECT_SOURCE_DIR}/styles
  DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/${APP_NAME})
install(FILES
  ${PROJECT_SOURCE_DIR}/data/geocoder-npl-tag-aliases.json
  DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/${APP_NAME}/data)

if(WITH_DBUS_ACTIVATION)
  file(READ ${CMAKE_CURRENT_SOURCE_DIR}/io.github.rinigus.OSMScoutServer.service
    DBUS_SERVICE_CONTENT)
  string(REPLACE "PREFIX/osmscout-server"
    "${SCOUT_RUNTIME_BINDIR}/${APP_NAME}"
    DBUS_SERVICE_CONTENT "${DBUS_SERVICE_CONTENT}")
  file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/io.github.rinigus.OSMScoutServer.service
    "${DBUS_SERVICE_CONTENT}")
  install(FILES ${CMAKE_CURRENT_BINARY_DIR}/io.github.rinigus.OSMScoutServer.service
    DESTINATION ${DBUS_SERVICE_PATH})
endif()

add_osmscout_translations(${APP_NAME})
