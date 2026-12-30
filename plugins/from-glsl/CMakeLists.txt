cmake_minimum_required(VERSION 3.20)
project(FromGlsl CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")

# One DLL for each folder make.py wrote to GENERATED.
set(FFGL ${CMAKE_CURRENT_SOURCE_DIR}/../../ffgl)
set(GLEW ${FFGL}/deps/glew-2.1.0)
set(SDK ${FFGL}/source/lib)
file(GLOB SDK_FILES ${SDK}/ffgl/*.cpp ${SDK}/ffglex/FFGLShader.cpp ${SDK}/ffglex/FFGLScreenQuad.cpp ${SDK}/ffglex/FFGLScoped*.cpp ${SDK}/ffglex/FFGLUtilities.cpp)
list(FILTER SDK_FILES EXCLUDE REGEX "/FFGL(Log|Shader)?\\.cpp$") # ../path/src/Main.cpp takes them in and says why.
list(APPEND SDK_FILES ${CMAKE_CURRENT_SOURCE_DIR}/../path/src/Main.cpp)
file(GLOB PLUGINS LIST_DIRECTORIES true ${GENERATED}/*)
foreach(FOLDER ${PLUGINS})
	get_filename_component(NAME ${FOLDER} NAME)
	add_library(${NAME} MODULE Shader.cpp ../path/src/PathPlugin.cpp ${SDK_FILES} ${FFGL}/build/windows/FFGLPlugins.def)
	target_include_directories(${NAME} PRIVATE ${FOLDER} ../path/src ${SDK} ${GLEW}/include)
	target_compile_definitions(${NAME} PRIVATE GLEW_STATIC NOMINMAX _CRT_SECURE_NO_WARNINGS)
	target_link_libraries(${NAME} PRIVATE ${GLEW}/lib/Release/x64/glew32s.lib opengl32)
	set_target_properties(${NAME} PROPERTIES LIBRARY_OUTPUT_DIRECTORY ${OUT} LIBRARY_OUTPUT_DIRECTORY_RELEASE ${OUT})
endforeach()
