@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul
title Actualizar y Compilar llama.cpp Hibrido (CUDA 13.5 sm_86 + Clang 23 znver3 + libomp)

echo ============================================================================
echo   ACTUALIZANDO Y COMPILANDO LLAMA.CPP OFICIAL (HIBRIDO CUDA + CLANG ZNVER3)
echo ============================================================================

set "BASE_DIR=%~dp0"
if not exist "%BASE_DIR%llama.cpp\CMakeLists.txt" (
    if exist "C:\Users\WALTHER\Aplicaciones\IA_Local\llama.cpp\CMakeLists.txt" (
        set "BASE_DIR=C:\Users\WALTHER\Aplicaciones\IA_Local\"
    )
)
set "LLAMA_DIR=%BASE_DIR%llama.cpp"
set "VS_VCVARS=C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars64.bat"
set "CUDA_PATH=C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v13.5"
set "LLVM_DIR=C:\Program Files\LLVM"
set "CMAKE_DIR=%LOCALAPPDATA%\Microsoft\WinGet\Packages\Kitware.CMake_Microsoft.Winget.Source_8wekyb3d8bbwe\cmake-4.5.2-windows-x86_64\bin"
set "NINJA_DIR=%LOCALAPPDATA%\Microsoft\WinGet\Packages\Ninja-build.Ninja_Microsoft.Winget.Source_8wekyb3d8bbwe"

if exist "%CMAKE_DIR%\cmake.exe" set "PATH=%CMAKE_DIR%;%PATH%"
if exist "%NINJA_DIR%\ninja.exe" set "PATH=%NINJA_DIR%;%PATH%"
set "PATH=%LLVM_DIR%\bin;%CUDA_PATH%\bin;%CUDA_PATH%\bin\x64;%PATH%"

call "%VS_VCVARS%"
if errorlevel 1 (
    echo [ERROR] No se pudo inicializar el entorno de Visual Studio 2026 C++.
    pause
    exit /b 1
)

cd /d "%LLAMA_DIR%"
echo.
echo [1/4] Actualizando repositorio oficial ggml-org/llama.cpp...
git pull --ff-only

echo.
echo [2/4] Compilando llama-server + ggml-cuda.dll (CUDA 13.5 sm_86 + FlashAttention + CUDA Graphs)...
cmake -B build -G Ninja ^
  -DCMAKE_POLICY_DEFAULT_CMP0141=NEW ^
  -DCMAKE_MSVC_DEBUG_INFORMATION_FORMAT=Embedded ^
  -DCMAKE_BUILD_TYPE=Release ^
  -DGGML_CUDA=ON ^
  -DCMAKE_CUDA_ARCHITECTURES=86 ^
  -DGGML_CUDA_FA=ON ^
  -DGGML_CUDA_FA_QUANTS="q4_0-q4_0;q4_1-q4_1;q5_0-q5_0;q5_1-q5_1;q8_0-q8_0;q8_0-q4_0;f16-f16;bf16-bf16;f8_e4m3-f8_e4m3" ^
  -DGGML_CUDA_GRAPHS=ON ^
  -DGGML_CUDA_COMPRESSION_MODE=speed ^
  -DGGML_NATIVE=ON ^
  -DGGML_AVX2=ON ^
  -DGGML_BMI2=ON ^
  -DGGML_OPENMP=OFF ^
  -DLLAMA_BUILD_SERVER=ON ^
  -DLLAMA_BUILD_TOOLS=ON ^
  -DLLAMA_BUILD_TESTS=OFF ^
  -DLLAMA_BUILD_EXAMPLES=OFF ^
  -DLLAMA_OPENSSL=OFF
if errorlevel 1 (
    echo [ERROR] Fallo la configuracion CMake de CUDA.
    pause
    exit /b 1
)

cmake --build build --config Release -j %NUMBER_OF_PROCESSORS%
if errorlevel 1 (
    echo [ERROR] Fallo la compilacion CUDA.
    pause
    exit /b 1
)

echo.
echo [3/4] Compilando ggml-cpu.dll + ggml-base.dll con LLVM Clang 23 (-O3 -march=znver3 + LLVM OpenMP 5.1)...
for /f "delims=" %%V in ('dir /b /ad "%LLVM_DIR%\lib\clang" 2^>nul') do set "CLANG_VER=%%V"
cmake -B build-clang -G Ninja ^
  -DCMAKE_TOOLCHAIN_FILE=cmake/x64-windows-llvm.cmake ^
  -DCMAKE_BUILD_TYPE=Release ^
  -DCMAKE_C_FLAGS="-O3 -march=znver3 -mtune=znver3 -fopenmp=libomp -I\"C:/Program Files/LLVM/lib/clang/%CLANG_VER%/include\"" ^
  -DCMAKE_CXX_FLAGS="-O3 -march=znver3 -mtune=znver3 -fopenmp=libomp -I\"C:/Program Files/LLVM/lib/clang/%CLANG_VER%/include\"" ^
  -DGGML_CUDA=OFF ^
  -DGGML_NATIVE=OFF ^
  -DGGML_AVX2=ON ^
  -DGGML_FMA=ON ^
  -DGGML_F16C=ON ^
  -DGGML_BMI2=ON ^
  -DGGML_OPENMP=ON ^
  -DOpenMP_C_FLAGS="-fopenmp=libomp" ^
  -DOpenMP_CXX_FLAGS="-fopenmp=libomp" ^
  -DOpenMP_C_LIB_NAMES="omp" ^
  -DOpenMP_CXX_LIB_NAMES="omp" ^
  -DOpenMP_omp_LIBRARY="C:/Program Files/LLVM/lib/libomp.lib" ^
  -DLLAMA_BUILD_TESTS=OFF ^
  -DLLAMA_BUILD_EXAMPLES=OFF ^
  -DLLAMA_BUILD_TOOLS=OFF ^
  -DLLAMA_BUILD_SERVER=OFF ^
  -DLLAMA_OPENSSL=OFF
if errorlevel 1 (
    echo [ERROR] Fallo la configuracion CMake de Clang znver3.
    pause
    exit /b 1
)

cmake --build build-clang --config Release --target ggml-cpu -j %NUMBER_OF_PROCESSORS%
if errorlevel 1 (
    echo [ERROR] Fallo la compilacion Clang znver3.
    pause
    exit /b 1
)

echo.
echo [4/4] Integrando binarios hibridos y DLLs de runtime...
copy /Y "%LLAMA_DIR%\build-clang\bin\ggml-base.dll" "%LLAMA_DIR%\build\bin\" >nul
copy /Y "%LLAMA_DIR%\build-clang\bin\ggml-cpu.dll" "%LLAMA_DIR%\build\bin\" >nul
copy /Y "%LLVM_DIR%\bin\libomp.dll" "%LLAMA_DIR%\build\bin\" >nul
copy /Y "%CUDA_PATH%\bin\x64\cudart64_13.dll" "%LLAMA_DIR%\build\bin\" >nul
copy /Y "%CUDA_PATH%\bin\x64\cublas64_13.dll" "%LLAMA_DIR%\build\bin\" >nul
copy /Y "%CUDA_PATH%\bin\x64\cublasLt64_13.dll" "%LLAMA_DIR%\build\bin\" >nul

echo.
echo ============================================================================
echo   COMPILACION HIBRIDA COMPLETADA EN: %LLAMA_DIR%\build\bin
echo ============================================================================
pause
