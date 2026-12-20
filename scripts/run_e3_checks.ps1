param([ValidateSet('regression','local','images','structure')][string]$Suite='regression')
$ErrorActionPreference='Stop'
$projectRoot=Split-Path -Parent $PSScriptRoot
$env:PYTHONUTF8='1'
$env:PYTHONUNBUFFERED='1'
$icarusRoot=if($env:FPGA_ICARUS_ROOT){$env:FPGA_ICARUS_ROOT}else{Join-Path $projectRoot '.local-tools/iverilog/app'}
$env:PATH=(Join-Path $icarusRoot 'bin')+';'+$env:PATH
$env:TEMP=Join-Path $projectRoot '.local-tools/tmp'
New-Item -ItemType Directory -Path $env:TEMP -Force | Out-Null
$env:TMP=$env:TEMP
$env:IVERILOG=Join-Path $icarusRoot 'bin/iverilog.exe'
$env:VVP=Join-Path $icarusRoot 'bin/vvp.exe'
$env:RTL_SIM='icarus_direct'
$pythonExe=if($env:PYTHON_EXE){$env:PYTHON_EXE}else{'python'}
$scripts=switch($Suite){
    'regression' {@('run_tests.py')}
    'local' {@('verify_e3.py')}
    'images' {@('verify_e3_images.py')}
    'structure' {@('check_project.py','test_project_structure.py')}
}
foreach($script in $scripts){
    & $pythonExe -u (Join-Path $PSScriptRoot $script)
    if($LASTEXITCODE -ne 0){throw "$script failed with exit code $LASTEXITCODE"}
}
