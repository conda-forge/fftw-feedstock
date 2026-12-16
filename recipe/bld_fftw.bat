mkdir build && cd build

set CMAKE_CONFIG="Release"

:: The impi variant builds the MPI distributed transforms
:: (fftw3[-f]_mpi) with the cmake-mpi.patch ENABLE_MPI option.
:: CMake's FindMPI does not know the conda impi-devel layout (its
:: compiler wrappers need the Intel compilers), so pass the MPI
:: location explicitly; same overrides as in conda-forge/hdf5-feedstock.
set "LIBRARY_PREFIX_FWD=%LIBRARY_PREFIX:\=/%"
set "CMAKE_MPI_ARGS="
if "%mpi%" == "impi" set "CMAKE_MPI_ARGS=-DENABLE_MPI=ON -DMPI_ASSUME_NO_BUILTIN_MPI=ON -DMPI_SKIP_COMPILER_WRAPPER=ON -DMPI_SKIP_GUESSING=ON -DMPI_C_LIB_NAMES=IMPI -DMPI_IMPI_LIBRARY:PATH=%LIBRARY_PREFIX_FWD%/lib/impi.lib -DMPI_C_ADDITIONAL_INCLUDE_DIRS:PATH=%LIBRARY_PREFIX_FWD%/include"

:: We use HAVE_SSE2 instead of ENABLE_SSE2 because FFTW's
:: CMakeLists.txt as of version 3.3.10 does not correctly
:: enable SSE2 on 64-bit Windows. See
:: https://github.com/FFTW/fftw3/issues/292
cmake -LAH -G"NMake Makefiles"                             ^
  -DCMAKE_INSTALL_PREFIX="%LIBRARY_PREFIX%"                ^
  -DCMAKE_PREFIX_PATH="%LIBRARY_PREFIX%"                   ^
  -DCMAKE_BUILD_TYPE="%CMAKE_CONFIG%"                      ^
  -DENABLE_THREADS=ON                                      ^
  -DWITH_COMBINED_THREADS=ON                               ^
  -DHAVE_SSE2=ON                                           ^
  -DENABLE_AVX=ON                                          ^
  -DLIBM_LIBRARY=LIBM-NOTFOUND                             ^
  %CMAKE_MPI_ARGS%                                         ^
  ..
if errorlevel 1 exit 1

cmake --build . --config %CMAKE_CONFIG% --target install
if errorlevel 1 exit 1

ctest --output-on-failure --timeout 100
if errorlevel 1 exit 1

del CMakeCache.txt

cmake -LAH -G"NMake Makefiles"                             ^
  -DCMAKE_INSTALL_PREFIX="%LIBRARY_PREFIX%"                ^
  -DCMAKE_PREFIX_PATH="%LIBRARY_PREFIX%"                   ^
  -DCMAKE_BUILD_TYPE="%CMAKE_CONFIG%"                      ^
  -DENABLE_THREADS=ON                                      ^
  -DWITH_COMBINED_THREADS=ON                               ^
  -DHAVE_SSE2=ON                                           ^
  -DENABLE_AVX=ON                                          ^
  -DENABLE_FLOAT=ON                                        ^
  -DLIBM_LIBRARY=LIBM-NOTFOUND                             ^
  %CMAKE_MPI_ARGS%                                         ^
  ..
if errorlevel 1 exit 1

cmake --build . --config %CMAKE_CONFIG% --target install
if errorlevel 1 exit 1

ctest --output-on-failure --timeout 100
if errorlevel 1 exit 1