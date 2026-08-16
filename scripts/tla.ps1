param(
    [Parameter(Position=0)]
    [string]$Command = "help",
    [Parameter(Position=1, ValueFromRemainingArguments=$true)]
    [string[]]$Rest
)

$ErrorActionPreference = "Stop"
$SkillDir = Split-Path -Parent $PSScriptRoot
$Jar = Join-Path $SkillDir "tools/tla2tools.jar"

function Fail([string]$Message) {
    Write-Error "tla-cli: $Message"
    exit 2
}

if (-not (Get-Command java -ErrorAction SilentlyContinue)) {
    Fail "未找到 java，请先安装 JDK/JRE 11+ 并加入 PATH"
}
if (-not (Test-Path -LiteralPath $Jar)) {
    Fail "缺少内置工具: $Jar"
}

function Usage {
@"
用法:
  .\scripts\tla.ps1 check <Spec.tla> [TLC参数...]
  .\scripts\tla.ps1 parse <Spec.tla> [SANY参数...]
  .\scripts\tla.ps1 simulate <Spec.tla> [TLC参数...]
  .\scripts\tla.ps1 pcal <Spec.tla> [PlusCal参数...]
  .\scripts\tla.ps1 tlc-help
  .\scripts\tla.ps1 sany-help
  .\scripts\tla.ps1 java-version
"@
}

function Invoke-InSpecDir([string]$Spec, [string[]]$ExtraArgs, [scriptblock]$Body) {
    if (-not (Test-Path -LiteralPath $Spec -PathType Leaf)) { Fail "找不到规格文件: $Spec" }
    $Resolved = (Resolve-Path -LiteralPath $Spec).Path
    $Dir = Split-Path -Parent $Resolved
    $Base = Split-Path -Leaf $Resolved
    Push-Location $Dir
    try { & $Body $Base $ExtraArgs } finally { Pop-Location }
}

switch ($Command) {
    "check" {
        if ($Rest.Count -lt 1) { Fail "check 需要 <Spec.tla>" }
        $Spec = $Rest[0]
        $ExtraArgs = @($Rest | Select-Object -Skip 1)
        Invoke-InSpecDir $Spec $ExtraArgs { param($Base, $EA) & java -XX:+UseParallelGC -jar $Jar @EA $Base; exit $LASTEXITCODE }
    }
    "parse" {
        if ($Rest.Count -lt 1) { Fail "parse 需要 <Spec.tla>" }
        $Spec = $Rest[0]
        $ExtraArgs = @($Rest | Select-Object -Skip 1)
        Invoke-InSpecDir $Spec $ExtraArgs { param($Base, $EA) & java -cp $Jar tla2sany.SANY @EA $Base; exit $LASTEXITCODE }
    }
    "simulate" {
        if ($Rest.Count -lt 1) { Fail "simulate 需要 <Spec.tla>" }
        $Spec = $Rest[0]
        $ExtraArgs = @($Rest | Select-Object -Skip 1)
        Invoke-InSpecDir $Spec $ExtraArgs { param($Base, $EA) & java -XX:+UseParallelGC -jar $Jar @EA -simulate $Base; exit $LASTEXITCODE }
    }
    "pcal" {
        if ($Rest.Count -lt 1) { Fail "pcal 需要 <Spec.tla>" }
        $Spec = $Rest[0]
        $ExtraArgs = @($Rest | Select-Object -Skip 1)
        Invoke-InSpecDir $Spec $ExtraArgs { param($Base, $EA) & java -cp $Jar pcal.trans @EA $Base; exit $LASTEXITCODE }
    }
    "tlc-help" { & java -jar $Jar -help; exit $LASTEXITCODE }
    "sany-help" { & java -cp $Jar tla2sany.SANY -help; exit $LASTEXITCODE }
    "java-version" { & java -version; exit $LASTEXITCODE }
    { $_ -in @("help", "-h", "--help") } { Usage; exit 0 }
    default { Usage; Fail "未知命令: $Command" }
}
