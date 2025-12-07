@ECHO OFF
REM Build INT8 (DOT4) FSR4 shaders for all quality presets and resolutions
REM This script generates the INT8 shader permutation headers required when FSR4_ENABLE_DOT4=1
REM
REM Usage: BuildFSR4Int8Shaders.bat "projectdir" "basedir" "outputdir"
REM   projectdir - Path to the project directory (e.g., Kits\FidelityFX\upscalers\dx12\)
REM   basedir    - Relative path from projectdir to SDK root (e.g., ..\..\ )
REM   outputdir  - Output directory for compiled shaders (e.g., $(OutDir))

set projectdir=%1
set basedir=%2
set outputdir=%3

:: Remove all quotes because arguments can contain them
set projectdir=%projectdir:"=%
set basedir=%basedir:"=%
set outputdir=%outputdir:"=%

:: Set the absolute path to the FidelityFX directory to avoid issues with long relative path names
pushd %projectdir%%basedir%
set sdkdir=%cd%
popd

:: Set additional variables with quotes to support paths with spaces
set outdir="%projectdir%%outputdir%ffx_sc_output"
set FFX_SC="%sdkdir%\tools\ffx_sc\bin\FidelityFX_SC.exe"
set FFX_SC_ARGS=-deps=gcc -enable-16bit-types -HV 2021 -O3 -T cs_6_4 -no-warnings -embed-arguments -reflection

set FSR4_SOURCE_PATH=%sdkdir%/upscalers/fsr4/dx12
set FSR4_INCLUDE_ARGS=-I %FSR4_SOURCE_PATH% -I%sdkdir%/api/internal/dx12

echo ========================================
echo Building INT8 FSR4 Shaders
echo SDK Dir: %sdkdir%
echo Output: %outdir%
echo ========================================

:: Build all quality presets
for %%Q in (native quality balanced performance drs ultraperf) do (
    echo.
    echo === Building %%Q preset ===
    call :BuildPreset %%Q
)

:done
echo.
echo ========================================
echo INT8 Shader Build Complete
echo ========================================
exit /b 0

:BuildPreset
set quality=%1
set FFX_MODEL_NAME_I8=fsr4_model_v07_i8_%quality%
set SHADER_PATH=%sdkdir%\upscalers\fsr4\internal\shaders\%FFX_MODEL_NAME_I8%

:: Build pre pass (pass 0) - resolution independent
echo Building %FFX_MODEL_NAME_I8% pass 0 (pre)...
set FFX_SHADER_NAME=%FFX_MODEL_NAME_I8%_0
set FSR4_I8_SC_ARGS=%FFX_SC_ARGS% -DMLSR_PASS_0=1 -E fsr4_model_v07_i8_pass0
%FFX_SC% %FSR4_I8_SC_ARGS% -name=%FFX_SHADER_NAME% %FSR4_INCLUDE_ARGS% -output=%outdir% "%SHADER_PATH%\passes_1080.hlsl"

:: Build resolution-specific passes 1-12 for each resolution
for %%R in (1080 2160 4320) do (
    echo Building %FFX_MODEL_NAME_I8% for resolution %%R...
    for /L %%P in (1,1,12) do (
        call :compileI8Pass %%P %%R
    )
)

:: Build post pass (pass 13) - resolution independent
echo Building %FFX_MODEL_NAME_I8% pass 13 (post)...
set FFX_SHADER_NAME=%FFX_MODEL_NAME_I8%_13
set FSR4_I8_SC_ARGS=%FFX_SC_ARGS% -DMLSR_PASS_13=1 -E fsr4_model_v07_i8_pass13
%FFX_SC% %FSR4_I8_SC_ARGS% -name=%FFX_SHADER_NAME% %FSR4_INCLUDE_ARGS% -output=%outdir% "%SHADER_PATH%\passes_1080.hlsl"

goto :EOF

:compileI8Pass
:: Compile INT8 pass %1 for resolution %2 (passes 1-12)
set pass=%1
set res=%2
set FFX_SHADER_NAME=%FFX_MODEL_NAME_I8%_%res%_%pass%
set FSR4_I8_SC_ARGS=%FFX_SC_ARGS% -DMLSR_PASS_%pass%=1 -E fsr4_model_v07_i8_pass%pass%
echo   Compiling %FFX_SHADER_NAME%...
%FFX_SC% %FSR4_I8_SC_ARGS% -name=%FFX_SHADER_NAME% %FSR4_INCLUDE_ARGS% -output=%outdir% "%SHADER_PATH%\passes_%res%.hlsl"
goto :EOF
