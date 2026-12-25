cmake_minimum_required(VERSION 3.20)
project(Path CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/bin)

set(FFGL ${CMAKE_CURRENT_SOURCE_DIR}/../../ffgl CACHE PATH "Checkout of github.com/resolume/ffgl")
set(GLEW ${FFGL}/deps/glew-2.1.0)

# One header holding every .glsl file as a string.
file(GLOB GLSL CONFIGURE_DEPENDS glsl/*.glsl)
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${GLSL})
set(HEADER "#pragma once\nnamespace glsl\n{\n")
foreach(FILE ${GLSL})
	get_filename_component(NAME ${FILE} NAME_WE)
	file(READ ${FILE} TEXT)
	string(APPEND HEADER "const char ${NAME}[] = R\"glsl(${TEXT})glsl\";\n")
endforeach()
file(CONFIGURE OUTPUT shaders.h CONTENT "${HEADER}}\n" @ONLY)

set(SDK ${FFGL}/source/lib)
file(GLOB SDK_FILES ${SDK}/ffgl/*.cpp ${SDK}/ffglex/FFGLShader.cpp ${SDK}/ffglex/FFGLScreenQuad.cpp ${SDK}/ffglex/FFGLScoped*.cpp ${SDK}/ffglex/FFGLUtilities.cpp)

foreach(PLUGIN Field Cells Escape Reaction Swarm Echo Sort Relief One OneSource)
	string(REPLACE OneSource One FILE ${PLUGIN})
	add_library(Path${PLUGIN} MODULE src/Path${FILE}.cpp src/PathPlugin.cpp ${SDK_FILES} ${FFGL}/build/windows/FFGLPlugins.def)
	target_include_directories(Path${PLUGIN} PRIVATE ${SDK} ${GLEW}/include ${CMAKE_CURRENT_BINARY_DIR})
	target_compile_definitions(Path${PLUGIN} PRIVATE GLEW_STATIC NOMINMAX _CRT_SECURE_NO_WARNINGS)
	target_link_libraries(Path${PLUGIN} PRIVATE ${GLEW}/lib/Release/x64/glew32s.lib opengl32)
	set_target_properties(Path${PLUGIN} PROPERTIES LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/bin)
endforeach()
target_compile_definitions(PathOneSource PRIVATE PATH_ONE_SOURCE)

# Path Player: runs the same DLLs without Resolume.
add_executable(PathPlayer WIN32 player/main.cpp player/App.cpp player/Host.cpp player/Audio.cpp player/Midi.cpp player/Ui.cpp player/Window.cpp player/Tools.cpp)
target_include_directories(PathPlayer PRIVATE ${SDK} ${GLEW}/include)
target_compile_definitions(PathPlayer PRIVATE GLEW_STATIC NOMINMAX UNICODE _UNICODE _CRT_SECURE_NO_WARNINGS _WIN32_WINNT=0x0A00)
target_link_libraries(PathPlayer PRIVATE ${GLEW}/lib/Release/x64/glew32s.lib opengl32 winmm ole32 windowscodecs gdi32 user32 shell32)
add_custom_command(TARGET PathPlayer POST_BUILD COMMAND ${CMAKE_COMMAND} -E copy_if_different ${CMAKE_CURRENT_SOURCE_DIR}/looks.txt $<TARGET_FILE_DIR:PathPlayer>)

# cmake --install build --prefix .   -> bin/ holds everything a user needs
set(ALL PathPlayer)
foreach(PLUGIN Field Cells Escape Reaction Swarm Echo Sort Relief One OneSource)
	list(APPEND ALL Path${PLUGIN})
endforeach()
install(TARGETS ${ALL} RUNTIME DESTINATION bin LIBRARY DESTINATION bin)
install(FILES looks.txt DESTINATION bin)
