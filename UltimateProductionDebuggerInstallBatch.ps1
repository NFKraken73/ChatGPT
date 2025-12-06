[CmdletBinding()]
param(
    [Parameter(Position=0)]
    [ValidateNotNullOrEmpty()]
    [string]$TargetPath = 'C:\Users\Tim\Desktop\Windows PowerShell-Skript (neu) (2).ps1',

    [switch]$Launch,

    [switch]$NoBackup
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Write-Info {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Green
}

function Write-WarningMessage {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Yellow
}

function Write-InstallerSummary {
    param([string]$Output)
    $lines = @(
        'Installation completed.',
        "Target path      : $TargetPath",
        "Bytes written    : $($Output.Length)",
        "Launch requested : $Launch",
        "Backup disabled  : $NoBackup"
    )
    $lines | ForEach-Object { Write-Info $_ }
}

$scriptContent = @'
<#
.SYNOPSIS
    Ultimate Production Debugger - Comprehensive multi-format script analysis and remediation toolkit.

.DESCRIPTION
    Provides a WPF-based interface for dragging, dropping, and analysing PowerShell, Batch, and CMD files. Implements
    32 advanced analysis routines covering security, compliance, performance, and operational readiness. Supports
    inline auto-remediation patches, Kubernetes-focused checks, and generates detailed reports with enriched error output.

.NOTES
    Author: ChatGPT (System Administrator, 20 years experience)
    Compatible with: PowerShell 7+ (Core)
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false, Position = 0)]
    [string[]]$Path,

    [Parameter(Mandatory = $false)]
    [string]$PolicyPath,

    [Parameter(Mandatory = $false)]
    [switch]$NoGui
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Assert-PowerShell7 {
    <#
    .SYNOPSIS
        Ensures the script is executing in PowerShell 7+ and performs a seamless re-launch if necessary.
    .DESCRIPTION
        Windows PowerShell 5.1 users frequently encounter #requires failures. This helper keeps the "PowerShell 7 only"
        contract by re-invoking the script in pwsh.exe when available and surfacing a detailed, actionable error when it is not.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [hashtable]$BoundParameters,

        [Parameter(Mandatory = $false)]
        [object[]]$RemainingArguments
    )

    if ($PSVersionTable.PSVersion.Major -ge 7) {
        return
    }

    $pwshCommand = $null
    try {
        $pwshCommand = Get-Command -Name 'pwsh' -ErrorAction Stop
    }
    catch {
        $pwshCommand = $null
    }

    if ($pwshCommand) {
        $currentScript = $MyInvocation.MyCommand.Path
        if ($currentScript) {
            $message = @(
                'Dieses Werkzeug ist ausschließlich für PowerShell 7 konzipiert.',
                'Aktuelle Sitzung: Windows PowerShell {0}' -f $PSVersionTable.PSVersion,
                "Starte automatisch neu über: $($pwshCommand.Path)"
            ) -join [Environment]::NewLine
            Write-Host $message -ForegroundColor Yellow

            $launchArgs = @('-NoLogo', '-File', $currentScript)

            if ($BoundParameters) {
                foreach ($entry in $BoundParameters.GetEnumerator()) {
                    $name = $entry.Key
                    $value = $entry.Value

                    if ($value -is [System.Management.Automation.SwitchParameter]) {
                        if ($value.IsPresent) {
                            $launchArgs += "-$name"
                        }
                        continue
                    }

                    if ($null -eq $value) {
                        continue
                    }

                    if ($value -is [System.Collections.IEnumerable] -and -not ($value -is [string])) {
                        foreach ($item in $value) {
                            $launchArgs += "-$name"
                            $launchArgs += $item
                        }
                    }
                    else {
                        $launchArgs += "-$name"
                        $launchArgs += $value
                    }
                }
            }

            if ($RemainingArguments) {
                $launchArgs += $RemainingArguments
            }

            $process = Start-Process -FilePath $pwshCommand.Path -ArgumentList $launchArgs -Wait -PassThru
            exit $process.ExitCode
        }
    }

    $nl = [Environment]::NewLine
    $detailedMessage = @(
        'Dieses Skript benötigt PowerShell 7 oder neuer.',
        'Aktuelle Version : {0}' -f $PSVersionTable.PSVersion,
        'Installationsinfo: https://aka.ms/PowerShell-Install',
        'Alternativ: winget install --id Microsoft.PowerShell --source winget'
    ) -join $nl

    $errorText = @(
        'ERROR: ResourceUnavailable : PowerShell 7 wird benötigt.',
        $detailedMessage,
        'Host            : {0}' -f $Host.Name,
        'Prozess         : {0}' -f $PID,
        'Culture         : {0}' -f [System.Globalization.CultureInfo]::CurrentCulture.Name,
        'UI Culture      : {0}' -f [System.Globalization.CultureInfo]::CurrentUICulture.Name
    ) -join $nl

    Write-Host $errorText -ForegroundColor Red
    exit 1
}

Assert-PowerShell7 -BoundParameters $PSBoundParameters -RemainingArguments $args

#region Utility helpers
function Write-DetailedError {
    <#
    .SYNOPSIS
        Emit detailed error information that mimics PowerShell, but with richer context.
    .DESCRIPTION
        Formats errors with execution context, call stack, target invocation details, and environment snapshot.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [System.Management.Automation.ErrorRecord]$ErrorRecord,

        [Parameter(Mandatory = $false)]
        [string]$ContextMessage,

        [Parameter(Mandatory = $false)]
        [switch]$ReThrow
    )

    $psStyle = $Host.PrivateData
    $errColor = if ($psStyle -and $psStyle.ErrorForegroundColor) { $psStyle.ErrorForegroundColor } else { 'Red' }

    $nl = [Environment]::NewLine
    $messageBuilder = New-Object System.Text.StringBuilder

    [void]$messageBuilder.AppendLine("$($psStyle.ErrorLabel ?? 'ERROR'): $($ErrorRecord.CategoryInfo.Category) : $($ErrorRecord.Exception.Message)")
    if ($ContextMessage) {
        [void]$messageBuilder.AppendLine("Context : $ContextMessage")
    }
    if ($ErrorRecord.InvocationInfo) {
        $inv = $ErrorRecord.InvocationInfo
        [void]$messageBuilder.AppendLine("Script  : {0}" -f ($inv.ScriptName ?? '[interactive]'))
        [void]$messageBuilder.AppendLine("Line    : {0} | {1}" -f $inv.ScriptLineNumber, $inv.Line.Trim())
        [void]$messageBuilder.AppendLine("Offset  : {0}" -f $inv.OffsetInLine)
    }
    $callStack = Get-PSCallStack | Select-Object -Skip 1
    if ($callStack) {
        [void]$messageBuilder.AppendLine('CallStack:')
        foreach ($frame in $callStack) {
            [void]$messageBuilder.AppendLine("    {0}:{1} -> {2}" -f $frame.ScriptName, $frame.ScriptLineNumber, $frame.FunctionName)
        }
    }
    $envSnapshot = @{
        Host      = $Host.Name
        Version   = $PSVersionTable.PSVersion.ToString()
        Platform  = $PSVersionTable.Platform
        Pid       = $PID
        Culture   = [System.Globalization.CultureInfo]::CurrentCulture.Name
        UIculture = [System.Globalization.CultureInfo]::CurrentUICulture.Name
    }
    [void]$messageBuilder.AppendLine('Environment:')
    foreach ($kvp in $envSnapshot.GetEnumerator()) {
        [void]$messageBuilder.AppendLine("    {0} = {1}" -f $kvp.Key, $kvp.Value)
    }

    $detailedMessage = $messageBuilder.ToString().TrimEnd()
    Write-Host $detailedMessage -ForegroundColor $errColor

    if ($ReThrow) {
        throw $ErrorRecord.Exception
    }
}

function Invoke-Safely {
    <#
    .SYNOPSIS
        Executes a scriptblock with enriched error handling.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [scriptblock]$ScriptBlock,

        [Parameter(Mandatory = $false)]
        [string]$Context,

        [Parameter(Mandatory = $false)]
        [switch]$Rethrow
    )

    try {
        & $ScriptBlock
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage $Context
        if ($Rethrow) {
            throw
        }
    }
}

function New-AnalysisContext {
    <#
    .SYNOPSIS
        Build a rich analysis context for a file.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [System.IO.FileInfo]$File
    )

    $content = Get-Content -Path $File.FullName -Raw -ErrorAction Stop
    $lines = $content -split '\r?\n'
    $sha256 = Get-FileHash -Path $File.FullName -Algorithm SHA256
    $parserErrors = $null
    $tokens = $null
    $ast = $null

    if ($File.Extension -match '\.(ps1|psm1|psd1)$') {
        $parserErrors = @()
        $tokens = @()
        $parseErrors = @()
        $ast = [System.Management.Automation.Language.Parser]::ParseFile(
            $File.FullName,
            [ref]$tokens,
            [ref]$parseErrors
        )
        $parserErrors = $parseErrors
    }

    return [pscustomobject]@{
        File         = $File
        Content      = $content
        Lines        = $lines
        Sha256       = $sha256.Hash
        Length       = $content.Length
        LineCount    = $lines.Count
        Ast          = $ast
        Tokens       = $tokens
        ParserErrors = $parserErrors
        Timestamp    = Get-Date
    }
}

function Add-AnalysisFinding {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [System.Collections.IList]$Collection,

        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [ValidateSet('Info','Low','Medium','High','Critical')]
        [string]$Severity,

        [Parameter(Mandatory)]
        [string]$Summary,

        [Parameter(Mandatory = $false)]
        [string]$Details,

        [Parameter(Mandatory = $false)]
        [string]$Recommendation,

        [Parameter(Mandatory = $false)]
        [scriptblock]$AutoFix
    )

    $Collection.Add([pscustomobject]@{
        Timestamp      = Get-Date
        Name           = $Name
        Severity       = $Severity
        Summary        = $Summary
        Details        = $Details
        Recommendation = $Recommendation
        AutoFix        = $AutoFix
    }) | Out-Null
}
#endregion Utility helpers

#region Analysis functions (32)
# The order of registration defines execution sequence.
$script:AnalysisRegistry = [System.Collections.Generic.List[pscustomobject]]::new()

function Register-AnalysisFunction {
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [ValidateSet('Superior','System','Kubernetes','General')]
        [string]$Category,

        [Parameter(Mandatory)]
        [scriptblock]$Function
    )

    $script:AnalysisRegistry.Add([pscustomobject]@{
        Name     = $Name
        Category = $Category
        Invoke   = $Function
    }) | Out-Null
}

# 1. File metadata
Register-AnalysisFunction -Name 'Get-FileMetadataAnalysis' -Category General -Function {
    param($context, $findings)
    try {
        Add-AnalysisFinding -Collection $findings -Name 'File Metadata' -Severity 'Info' -Summary "File size: $($context.Length) chars, lines: $($context.LineCount)" -Details "SHA256: $($context.Sha256)" -Recommendation 'Maintain checksum inventory for baseline comparisons.'
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-FileMetadataAnalysis'
    }
}

# 2. Hash reputation placeholder (uses VirusTotal API optional)
Register-AnalysisFunction -Name 'Get-HashReputationAnalysis' -Category Superior -Function {
    param($context, $findings)
    try {
        $hash = $context.Sha256
        Add-AnalysisFinding -Collection $findings -Name 'Hash Reputation' -Severity 'Low' -Summary "SHA256 computed" -Details "Use $hash for external reputation lookups." -Recommendation 'Submit hash to security tooling (VirusTotal, Defender).'
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-HashReputationAnalysis'
    }
}

# 3. Parser diagnostics
Register-AnalysisFunction -Name 'Get-ParserDiagnostics' -Category General -Function {
    param($context, $findings)
    if ($null -eq $context.Ast) { return }
    try {
        if ($context.ParserErrors.Count -gt 0) {
            foreach ($err in $context.ParserErrors) {
                Add-AnalysisFinding -Collection $findings -Name 'Parser Diagnostic' -Severity 'High' -Summary $err.Message -Details ("Line {0}:{1}" -f $err.Extent.StartLineNumber, $err.Extent.StartColumnNumber) -Recommendation 'Resolve parser errors before deployment.'
            }
        }
        else {
            Add-AnalysisFinding -Collection $findings -Name 'Parser Diagnostic' -Severity 'Info' -Summary 'No PowerShell parser errors detected.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-ParserDiagnostics'
    }
}

# 4. Complexity analysis
Register-AnalysisFunction -Name 'Measure-ScriptComplexity' -Category Superior -Function {
    param($context, $findings)
    try {
        if ($null -eq $context.Ast) {
            Add-AnalysisFinding -Collection $findings -Name 'Script Complexity' -Severity 'Info' -Summary 'Complexity analysis skipped (non-PowerShell file).'
            return
        }
        $functions = $context.Ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)
        $loops = $context.Ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.LoopStatementAst] }, $true)
        $ifStatements = $context.Ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.IfStatementAst] }, $true)
        $complexity = $loops.Count + $ifStatements.Count + $functions.Count
        $severity = if ($complexity -gt 50) { 'High' } elseif ($complexity -gt 20) { 'Medium' } else { 'Low' }
        Add-AnalysisFinding -Collection $findings -Name 'Script Complexity' -Severity $severity -Summary "Functional elements: $($functions.Count), Branches: $($ifStatements.Count), Loops: $($loops.Count)" -Details "Estimated cyclomatic complexity: $complexity" -Recommendation 'Refactor into modules if complexity exceeds team threshold.'
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Measure-ScriptComplexity'
    }
}

# 5. External command usage
Register-AnalysisFunction -Name 'Get-ExternalCommandUsage' -Category System -Function {
    param($context, $findings)
    try {
        $regex = '(?im)\b(cmd|wscript|cscript|mshta|powershell|python|curl|wget|bitsadmin|certutil)\b'
        $matches = [regex]::Matches($context.Content, $regex)
        if ($matches.Count -gt 0) {
            $unique = $matches | ForEach-Object { $_.Value } | Sort-Object -Unique
            Add-AnalysisFinding -Collection $findings -Name 'External Command Usage' -Severity 'Medium' -Summary "External executables referenced: $($unique -join ', ')" -Details 'Review external calls for security implications.' -Recommendation 'Whitelist expected tools and restrict others via AppLocker or WDAC.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-ExternalCommandUsage'
    }
}

# 6. Obfuscation indicators
Register-AnalysisFunction -Name 'Get-ObfuscationIndicators' -Category Superior -Function {
    param($context, $findings)
    try {
        $indicators = @()
        if ($context.Content -match '(?im)[a-z0-9]{40,}') { $indicators += 'Long suspicious strings' }
        if ($context.Content -match '(?i)frombase64string') { $indicators += 'Base64 decoding' }
        if ($context.Content -match '(?i)char\((\d+,?){5,}\)') { $indicators += 'Character array assembly' }
        if ($indicators) {
            Add-AnalysisFinding -Collection $findings -Name 'Obfuscation Indicators' -Severity 'High' -Summary ($indicators -join '; ') -Recommendation 'Deobfuscate script and review intent.'
        }
        else {
            Add-AnalysisFinding -Collection $findings -Name 'Obfuscation Indicators' -Severity 'Low' -Summary 'No obvious obfuscation patterns detected.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-ObfuscationIndicators'
    }
}

# 7. Hardcoded credentials
Register-AnalysisFunction -Name 'Get-HardcodedCredentialCheck' -Category Superior -Function {
    param($context, $findings)
    try {
        $credentialPattern = '(?im)(password|passwd|pwd|token|apikey|secret)\s*[:=]\s*["'']?[\w\-\+/=]{8,}'
        $matches = [regex]::Matches($context.Content, $credentialPattern)
        if ($matches.Count -gt 0) {
            Add-AnalysisFinding -Collection $findings -Name 'Hardcoded Credentials' -Severity 'Critical' -Summary "Potential secrets discovered: $($matches.Count)" -Recommendation 'Migrate secrets to secure vault (Azure KeyVault, HashiCorp Vault).' -AutoFix {
                param($context)
                $backup = $context.File.FullName + '.bak'
                Copy-Item -Path $context.File.FullName -Destination $backup -Force
                $redacted = [regex]::Replace($context.Content, $credentialPattern, '$1 = <REDACTED>')
                Set-Content -Path $context.File.FullName -Value $redacted -Encoding UTF8
                "Secrets redacted. Backup stored at $backup"
            }
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-HardcodedCredentialCheck'
    }
}

# 8. Network usage
Register-AnalysisFunction -Name 'Get-NetworkUsageAnalysis' -Category System -Function {
    param($context, $findings)
    try {
        $netPattern = '(?im)\b(http|https|ftp|smb|nfs|tcp|udp|port|socket)\b'
        $matches = [regex]::Matches($context.Content, $netPattern)
        if ($matches.Count -gt 0) {
            $domains = [regex]::Matches($context.Content, '(?im)\b(?:https?|ftp)://[^\s''"]+') | ForEach-Object { $_.Value } | Sort-Object -Unique
            Add-AnalysisFinding -Collection $findings -Name 'Network Activity' -Severity 'Medium' -Summary "Network-related keywords found." -Details (($domains -join [Environment]::NewLine) ?? 'No explicit URLs captured.') -Recommendation 'Validate network endpoints and ensure TLS enforcement.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-NetworkUsageAnalysis'
    }
}

# 9. Registry interaction
Register-AnalysisFunction -Name 'Get-RegistryInteractionAnalysis' -Category System -Function {
    param($context, $findings)
    try {
        $pattern = '(?im)Registry::|New-ItemProperty|Set-ItemProperty|reg.exe'
        if ($context.Content -match $pattern) {
            Add-AnalysisFinding -Collection $findings -Name 'Registry Interaction' -Severity 'Medium' -Summary 'Registry modifications detected.' -Recommendation 'Confirm registry paths, capture change advisory, ensure rollback plan.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-RegistryInteractionAnalysis'
    }
}

# 10. Service modification
Register-AnalysisFunction -Name 'Get-ServiceModificationAnalysis' -Category System -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)(New|Set)-Service|sc.exe') {
            Add-AnalysisFinding -Collection $findings -Name 'Service Modification' -Severity 'Medium' -Summary 'Service definitions located.' -Recommendation 'Validate service credentials and recovery options.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-ServiceModificationAnalysis'
    }
}

# 11. Scheduled task
Register-AnalysisFunction -Name 'Get-ScheduledTaskInteractionAnalysis' -Category System -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)(Register|Set)-ScheduledTask|schtasks.exe') {
            Add-AnalysisFinding -Collection $findings -Name 'Scheduled Task Interaction' -Severity 'Medium' -Summary 'Scheduled task operations identified.' -Recommendation 'Ensure compliance with maintenance windows and logging.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-ScheduledTaskInteractionAnalysis'
    }
}

# 12. Privilege escalation
Register-AnalysisFunction -Name 'Get-PrivilegeEscalationCheck' -Category Superior -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)SeDebugPrivilege|SeImpersonatePrivilege|runas|psexec') {
            Add-AnalysisFinding -Collection $findings -Name 'Privilege Escalation Indicators' -Severity 'High' -Summary 'Potential privilege escalation functionality detected.' -Recommendation 'Review execution context and least privilege compliance.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-PrivilegeEscalationCheck'
    }
}

# 13. Persistence mechanisms
Register-AnalysisFunction -Name 'Get-PersistenceMechanismAnalysis' -Category Superior -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)RunOnce|RunServices|Startup|Winlogon|HKLM:|HKCU:') {
            Add-AnalysisFinding -Collection $findings -Name 'Persistence Mechanism' -Severity 'High' -Summary 'Persistence related operations found.' -Recommendation 'Verify persistence is intentional and documented.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-PersistenceMechanismAnalysis'
    }
}

# 14. Logging and tracing
Register-AnalysisFunction -Name 'Get-LoggingAndTracingAnalysis' -Category General -Function {
    param($context, $findings)
    try {
        if ($context.Content -notmatch '(?im)Write-EventLog|Start-Transcript|Write-Verbose|Write-Information') {
            Add-AnalysisFinding -Collection $findings -Name 'Logging & Tracing' -Severity 'Medium' -Summary 'No explicit logging detected.' -Recommendation 'Implement structured logging (Write-Information, Start-Transcript, Log Analytics).' -AutoFix {
                param($context)
                $insertion = "Write-Information -MessageData 'Audit: Script started at $(Get-Date -Format o)'"
                $updated = $insertion + [Environment]::NewLine + $context.Content
                Set-Content -Path $context.File.FullName -Value $updated -Encoding UTF8
                'Telemetry bootstrap inserted at top of file.'
            }
        }
        else {
            Add-AnalysisFinding -Collection $findings -Name 'Logging & Tracing' -Severity 'Low' -Summary 'Logging statements present.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-LoggingAndTracingAnalysis'
    }
}

# 15. Error handling quality
Register-AnalysisFunction -Name 'Get-ErrorHandlingAnalysis' -Category Superior -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)try\s*{') {
            Add-AnalysisFinding -Collection $findings -Name 'Error Handling' -Severity 'Low' -Summary 'Structured error handling detected.'
        }
        else {
            Add-AnalysisFinding -Collection $findings -Name 'Error Handling' -Severity 'Medium' -Summary 'Lack of structured error handling.' -Recommendation 'Wrap risky operations in try/catch and use Write-Error with rich metadata.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-ErrorHandlingAnalysis'
    }
}

# 16. Command execution risk
Register-AnalysisFunction -Name 'Get-CommandExecutionRiskAnalysis' -Category Superior -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)Invoke-Expression|IEX|ScriptBlock|Add-Type') {
            Add-AnalysisFinding -Collection $findings -Name 'Command Execution Risk' -Severity 'High' -Summary 'Dynamic execution patterns discovered.' -Recommendation 'Replace Invoke-Expression with safe alternatives (call operators, parameterized cmdlets).'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-CommandExecutionRiskAnalysis'
    }
}

# 17. Module dependency
Register-AnalysisFunction -Name 'Get-ModuleDependencyAnalysis' -Category System -Function {
    param($context, $findings)
    try {
        $modules = [regex]::Matches($context.Content, '(?im)Import-Module\s+([^\s;]+)') | ForEach-Object { $_.Groups[1].Value }
        if ($modules) {
            $moduleDetails = $modules | Sort-Object -Unique
            Add-AnalysisFinding -Collection $findings -Name 'Module Dependencies' -Severity 'Info' -Summary ($moduleDetails -join ', ') -Recommendation 'Ensure required modules are version pinned in deployment manifests.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-ModuleDependencyAnalysis'
    }
}

# 18. Environment modification
Register-AnalysisFunction -Name 'Get-EnvironmentModificationAnalysis' -Category System -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)Set-Item\s+Env:|\$env:') {
            Add-AnalysisFinding -Collection $findings -Name 'Environment Variable Modification' -Severity 'Medium' -Summary 'Environment manipulation detected.' -Recommendation 'Document environment requirements and ensure cleanup.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-EnvironmentModificationAnalysis'
    }
}

# 19. File system impact
Register-AnalysisFunction -Name 'Get-FileSystemImpactAnalysis' -Category System -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)Remove-Item|Set-Content|Out-File|Copy-Item|Move-Item') {
            Add-AnalysisFinding -Collection $findings -Name 'File System Impact' -Severity 'Medium' -Summary 'File system mutations identified.' -Recommendation 'Confirm idempotency and backup strategy before execution.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-FileSystemImpactAnalysis'
    }
}

# 20. Resource usage estimation
Register-AnalysisFunction -Name 'Get-ResourceUsageEstimation' -Category Superior -Function {
    param($context, $findings)
    try {
        $estimatedSeconds = [regex]::Matches($context.Content, '(?im)Start-Sleep\s+-Seconds\s+(\d+)') | ForEach-Object { [int]$_.Groups[1].Value } | Measure-Object -Sum
        $total = if ($estimatedSeconds) { $estimatedSeconds.Sum } else { 0 }
        Add-AnalysisFinding -Collection $findings -Name 'Resource Usage Estimate' -Severity 'Info' -Summary "Estimated wait time: $total seconds" -Recommendation 'Evaluate need for asynchronous or job-based execution if wait time is high.'
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-ResourceUsageEstimation'
    }
}

# 21. Input validation analysis
Register-AnalysisFunction -Name 'Get-InputValidationAnalysis' -Category Superior -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)\[Parameter\(') {
            if ($context.Content -notmatch '(?im)Validate') {
                Add-AnalysisFinding -Collection $findings -Name 'Input Validation' -Severity 'Medium' -Summary 'Parameters declared without validation attributes.' -Recommendation 'Add ValidateNotNullOrEmpty, ValidateSet, or script validation as needed.'
            }
            else {
                Add-AnalysisFinding -Collection $findings -Name 'Input Validation' -Severity 'Low' -Summary 'Validation attributes detected.'
            }
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-InputValidationAnalysis'
    }
}

# 22. Output handling analysis
Register-AnalysisFunction -Name 'Get-OutputHandlingAnalysis' -Category General -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)Write-Host') {
            Add-AnalysisFinding -Collection $findings -Name 'Output Handling' -Severity 'Low' -Summary 'Write-Host usage detected.' -Recommendation 'Consider Write-Information/Write-Output for automation compatibility.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-OutputHandlingAnalysis'
    }
}

# 23. Remoting usage
Register-AnalysisFunction -Name 'Get-RemotingUsageAnalysis' -Category System -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)Invoke-Command|Enter-PSSession|New-PSSession|WinRM') {
            Add-AnalysisFinding -Collection $findings -Name 'Remoting Usage' -Severity 'Medium' -Summary 'PowerShell remoting operations detected.' -Recommendation 'Ensure Just Enough Administration (JEA) roles are defined.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-RemotingUsageAnalysis'
    }
}

# 24. Security baseline comparison
Register-AnalysisFunction -Name 'Get-SecurityBaselineComparison' -Category Superior -Function {
    param($context, $findings)
    try {
        $baselineKeywords = @('CIS','STIG','NIST','ISO27001')
        $found = $baselineKeywords | Where-Object { $context.Content -match $_ }
        if ($found) {
            Add-AnalysisFinding -Collection $findings -Name 'Security Baseline' -Severity 'Info' -Summary "References to standards: $($found -join ', ')"
        }
        else {
            Add-AnalysisFinding -Collection $findings -Name 'Security Baseline' -Severity 'Medium' -Summary 'No explicit security standard references detected.' -Recommendation 'Map controls to organizational baseline to support audits.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-SecurityBaselineComparison'
    }
}

# 25. Compatibility matrix
Register-AnalysisFunction -Name 'Get-CompatibilityMatrixAnalysis' -Category Superior -Function {
    param($context, $findings)
    try {
        $versions = [regex]::Matches($context.Content, '(?im)Requires\s*-Version\s*(\d+(?:\.\d+)*)') | ForEach-Object { $_.Groups[1].Value }
        if ($versions) {
            Add-AnalysisFinding -Collection $findings -Name 'Compatibility Matrix' -Severity 'Info' -Summary "Declared requirements: $($versions -join ', ')" -Recommendation 'Ensure deployment hosts meet minimum version requirements.'
        }
        else {
            Add-AnalysisFinding -Collection $findings -Name 'Compatibility Matrix' -Severity 'Low' -Summary 'No PowerShell version requirement declared.' -Recommendation 'Add #requires -Version for clarity.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-CompatibilityMatrixAnalysis'
    }
}

# 26. Performance benchmark
Register-AnalysisFunction -Name 'Get-PerformanceBenchmarkAnalysis' -Category Superior -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)Measure-Command') {
            Add-AnalysisFinding -Collection $findings -Name 'Performance Benchmark' -Severity 'Low' -Summary 'Performance measurement instrumentation present.'
        }
        else {
            Add-AnalysisFinding -Collection $findings -Name 'Performance Benchmark' -Severity 'Medium' -Summary 'No performance measurement instrumentation found.' -Recommendation 'Capture benchmark data using Measure-Command or Stopwatch for critical paths.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-PerformanceBenchmarkAnalysis'
    }
}

# 27. Secret scanning advanced (entropy)
Register-AnalysisFunction -Name 'Get-SecretScanningAnalysis' -Category Superior -Function {
    param($context, $findings)
    try {
        $linesWithEntropy = @()
        for ($i = 0; $i -lt $context.Lines.Count; $i++) {
            $line = $context.Lines[$i]
            if ($line.Length -lt 8) { continue }
            $entropy = Get-StringEntropy -InputObject $line
            if ($entropy -gt 4.0) {
                $linesWithEntropy += "Line {0}: {1}" -f ($i + 1), $line.Trim()
            }
        }
        if ($linesWithEntropy.Count -gt 0) {
            Add-AnalysisFinding -Collection $findings -Name 'High Entropy Secrets' -Severity 'High' -Summary 'Potential secrets detected via entropy analysis.' -Details ($linesWithEntropy -join [Environment]::NewLine) -Recommendation 'Inspect highlighted lines and migrate secrets to a vault.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-SecretScanningAnalysis'
    }
}

function Get-StringEntropy {
    param(
        [Parameter(Mandatory)]
        [string]$InputObject
    )

    $counts = @{}
    foreach ($char in $InputObject.ToCharArray()) {
        if (-not $counts.ContainsKey($char)) { $counts[$char] = 0 }
        $counts[$char]++
    }
    $length = $InputObject.Length
    $entropy = 0.0
    foreach ($value in $counts.Values) {
        $prob = $value / $length
        $entropy -= $prob * ([Math]::Log($prob, 2))
    }
    return [Math]::Round($entropy, 3)
}

# 28. Compliance control mapping
Register-AnalysisFunction -Name 'Get-ComplianceControlMapping' -Category Superior -Function {
    param($context, $findings)
    try {
        $controls = @('AC-2','AC-17','AU-2','CM-6','CM-7','IR-4','SC-7')
        $mapped = $controls | Where-Object { $context.Content -match $_ }
        if ($mapped) {
            Add-AnalysisFinding -Collection $findings -Name 'Compliance Control Mapping' -Severity 'Info' -Summary "Controls referenced: $($mapped -join ', ')"
        }
        else {
            Add-AnalysisFinding -Collection $findings -Name 'Compliance Control Mapping' -Severity 'Medium' -Summary 'No compliance control identifiers detected.' -Recommendation 'Annotate scripts with relevant control IDs for audit traceability.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-ComplianceControlMapping'
    }
}

# 29. Cloud resource interaction
Register-AnalysisFunction -Name 'Get-CloudResourceInteractionAnalysis' -Category Superior -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)Az\.|AWS|gcloud|Connect-AzAccount|New-Az|Set-Az') {
            Add-AnalysisFinding -Collection $findings -Name 'Cloud Resource Interaction' -Severity 'Medium' -Summary 'Cloud provider interactions detected.' -Recommendation 'Ensure least-privilege cloud roles and MFA enforcement.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-CloudResourceInteractionAnalysis'
    }
}

# 30. Container impact analysis
Register-AnalysisFunction -Name 'Get-ContainerImpactAnalysis' -Category Kubernetes -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)kubectl|helm|docker|containerd') {
            Add-AnalysisFinding -Collection $findings -Name 'Container Impact' -Severity 'High' -Summary 'Container orchestration commands detected.' -Recommendation 'Validate RBAC policies and namespace scoping prior to execution.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-ContainerImpactAnalysis'
    }
}

# 31. Backup and recovery check
Register-AnalysisFunction -Name 'Get-BackupAndRecoveryCheck' -Category System -Function {
    param($context, $findings)
    try {
        if ($context.Content -match '(?im)Backup|Export|Checkpoint|Snapshot') {
            Add-AnalysisFinding -Collection $findings -Name 'Backup & Recovery' -Severity 'Info' -Summary 'Backup related operations present.' -Recommendation 'Verify retention policies and test recovery plans regularly.'
        }
        else {
            Add-AnalysisFinding -Collection $findings -Name 'Backup & Recovery' -Severity 'Medium' -Summary 'No backup safeguards detected.' -Recommendation 'Implement backup or checkpoint logic before destructive operations.'
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-BackupAndRecoveryCheck'
    }
}

# 32. Custom policy deviation analysis
Register-AnalysisFunction -Name 'Get-CustomPolicyDeviationAnalysis' -Category Superior -Function {
    param($context, $findings, $policy)
    try {
        if (-not $policy) { return }
        $violations = @()
        foreach ($rule in $policy.Rules) {
            if ($context.Content -notmatch $rule.Pattern) {
                $violations += [pscustomobject]@{ Rule = $rule.Name; Recommendation = $rule.Recommendation }
            }
        }
        if ($violations.Count -gt 0) {
            $details = $violations | ForEach-Object { "Rule: {0} -> {1}" -f $_.Rule, $_.Recommendation }
            Add-AnalysisFinding -Collection $findings -Name 'Custom Policy Deviation' -Severity 'High' -Summary 'Custom policy violations detected.' -Details ($details -join [Environment]::NewLine)
        }
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Get-CustomPolicyDeviationAnalysis'
    }
}
#endregion Analysis functions

function Get-CustomPolicy {
    param(
        [Parameter(Mandatory = $false)]
        [string]$Path
    )

    if (-not $Path -or -not (Test-Path -Path $Path)) { return $null }

    try {
        return Get-Content -Path $Path -Raw | ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        Write-DetailedError -ErrorRecord $_ -ContextMessage 'Parsing custom policy failed.'
        return $null
    }
}

function Invoke-Analysis {
    param(
        [Parameter(Mandatory)]
        [System.IO.FileInfo]$File,

        [Parameter(Mandatory = $false)]
        $Policy,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Superior','System','Kubernetes','General','All')]
        [string]$Mode = 'All'
    )

    $context = New-AnalysisContext -File $File
    $findings = New-Object System.Collections.Generic.List[object]

    foreach ($entry in $script:AnalysisRegistry) {
        if ($Mode -ne 'All' -and $Mode -ne $entry.Category -and $entry.Category -ne 'General') { continue }
        $params = @($context, $findings)
        if ($entry.Name -eq 'Get-CustomPolicyDeviationAnalysis') {
            $params += $Policy
        }
        $currentEntry = $entry
        $currentParams = $params
        Invoke-Safely -ScriptBlock { & $currentEntry.Invoke @currentParams } -Context "Running $($currentEntry.Name)"
    }

    [pscustomobject]@{
        File     = $File.FullName
        Findings = $findings
        Context  = $context
    }
}

function Invoke-AllAnalyses {
    param(
        [Parameter(Mandatory)]
        [string[]]$Paths,

        [Parameter(Mandatory = $false)]
        $Policy,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Superior','System','Kubernetes','General','All')]
        [string]$Mode = 'All'
    )

    $results = New-Object System.Collections.Generic.List[object]
    foreach ($path in $Paths) {
        try {
            $file = Get-Item -Path $path -ErrorAction Stop
            $analysis = Invoke-Analysis -File $file -Policy $Policy -Mode $Mode
            $results.Add($analysis) | Out-Null
        }
        catch {
            Write-DetailedError -ErrorRecord $_ -ContextMessage "Failed to analyse $path"
        }
    }
    return $results
}

function New-ReportText {
    param(
        [Parameter(Mandatory)]
        $Results
    )

    $sb = New-Object System.Text.StringBuilder
    foreach ($result in $Results) {
        [void]$sb.AppendLine("File: {0}" -f $result.File)
        [void]$sb.AppendLine('------------------------------------------------------------')
        foreach ($finding in $result.Findings) {
            [void]$sb.AppendLine("[{0}] {1}" -f $finding.Severity, $finding.Name)
            [void]$sb.AppendLine("Summary       : {0}" -f $finding.Summary)
            if ($finding.Details) {
                [void]$sb.AppendLine("Details       : {0}" -f $finding.Details)
            }
            if ($finding.Recommendation) {
                [void]$sb.AppendLine("Recommendation: {0}" -f $finding.Recommendation)
            }
            [void]$sb.AppendLine()
        }
        [void]$sb.AppendLine()
    }
    return $sb.ToString()
}

function Invoke-AutoFix {
    param(
        [Parameter(Mandatory)]
        $Results
    )

    foreach ($result in $Results) {
        foreach ($finding in $result.Findings) {
            if ($null -ne $finding.AutoFix) {
                try {
                    $context = $result.Context
                    $output = & $finding.AutoFix.Invoke($context)
                    Write-Host "[AutoFix] $($result.File) -> $($finding.Name): $output" -ForegroundColor Green
                }
                catch {
                    Write-DetailedError -ErrorRecord $_ -ContextMessage "AutoFix failed for $($finding.Name) in $($result.File)"
                }
            }
        }
    }
}

#region GUI
function Start-UltimateDebuggerGui {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$PolicyPath
    )

    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
    $xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Ultimate Production Debugger" Height="520" Width="900" Background="#FF1D1D1D" WindowStartupLocation="CenterScreen" AllowsTransparency="False">
    <Grid Margin="10">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
        </Grid.RowDefinitions>
        <TextBlock Text="DRAG DROP MULTI-FORMAT FILES (ps1, .bat, .cmd) FOR ULTIMATE ANALYSIS" Foreground="White" FontSize="20" HorizontalAlignment="Center" Margin="0,0,0,10"/>
        <UniformGrid Grid.Row="1" Rows="1" Columns="6" Margin="0,0,0,10">
            <Button x:Name="SuperiorButton" Content="SUPERIOR ANALYSIS" Margin="5" Background="#FF5C6BC0" Foreground="White" FontWeight="Bold" Height="60"/>
            <Button x:Name="SystemButton" Content="SYSTEM ONLY" Margin="5" Background="#FF26A69A" Foreground="White" FontWeight="Bold" Height="60"/>
            <Button x:Name="SummaryButton" Content="[SUMMARY] COPY REPORT" Margin="5" Background="#FFFFB74D" Foreground="Black" FontWeight="Bold" Height="60"/>
            <Button x:Name="AutoFixButton" Content="AUTO-FIX (REAL)" Margin="5" Background="#FFEF5350" Foreground="White" FontWeight="Bold" Height="60"/>
            <Button x:Name="KubernetesButton" Content="KUBERNETES" Margin="5" Background="#FF42A5F5" Foreground="White" FontWeight="Bold" Height="60"/>
            <Button x:Name="ClearButton" Content="CLEAR" Margin="5" Background="#FF757575" Foreground="White" FontWeight="Bold" Height="60"/>
        </UniformGrid>
        <RichTextBox x:Name="OutputBox" Grid.Row="2" VerticalScrollBarVisibility="Auto" Background="Black" Foreground="#FF00FF00" FontFamily="Consolas" FontSize="14" IsReadOnly="True" AllowDrop="True" />
    </Grid>
</Window>
"@

    $stringReader = New-Object System.IO.StringReader $xaml
    $xmlReader = [System.Xml.XmlReader]::Create($stringReader)
    $window = [Windows.Markup.XamlReader]::Load($xmlReader)

    $outputBox = $window.FindName('OutputBox')
    $superiorButton = $window.FindName('SuperiorButton')
    $systemButton = $window.FindName('SystemButton')
    $summaryButton = $window.FindName('SummaryButton')
    $autoFixButton = $window.FindName('AutoFixButton')
    $kubernetesButton = $window.FindName('KubernetesButton')
    $clearButton = $window.FindName('ClearButton')

    $loadedFiles = New-Object System.Collections.Generic.List[string]
    $policy = Get-CustomPolicy -Path $PolicyPath
    $latestResults = $null

    $appendOutput = {
        param([string]$Text, [switch]$Clear)
        $document = $outputBox.Document
        if ($Clear) {
            $document.Blocks.Clear()
        }
        $paragraph = New-Object Windows.Documents.Paragraph
        $paragraph.Inlines.Add($Text)
        $document.Blocks.Add($paragraph)
        $outputBox.ScrollToEnd()
    }

    $runAnalysis = {
        param([ValidateSet('Superior','System','Kubernetes','All')]$Mode = 'All')
        if ($loadedFiles.Count -eq 0) {
            & $appendOutput.Invoke('No files loaded. Drag & drop files into the console area or pass -Path when launching.', $false)
            return
        }
        & $appendOutput.Invoke("Running $Mode analysis on $($loadedFiles.Count) file(s)...", $false)
        $latestResults = Invoke-AllAnalyses -Paths $loadedFiles.ToArray() -Policy $policy -Mode $Mode
        $report = New-ReportText -Results $latestResults
        & $appendOutput.Invoke($report, $true)
    }

    $window.Add_Drop({
        param($sender, $args)
        if ($args.Data.GetDataPresent([System.Windows.DataFormats]::FileDrop)) {
            $files = $args.Data.GetData([System.Windows.DataFormats]::FileDrop)
            foreach ($file in $files) {
                if (-not (Test-Path $file)) { continue }
                if ($loadedFiles -notcontains $file) {
                    $loadedFiles.Add($file)
                }
            }
            & $appendOutput.Invoke("Loaded files:`n - " + ($loadedFiles -join "`n - "), $true)
        }
    })

    $superiorButton.Add_Click({ & $runAnalysis.Invoke('Superior') })
    $systemButton.Add_Click({ & $runAnalysis.Invoke('System') })
    $kubernetesButton.Add_Click({ & $runAnalysis.Invoke('Kubernetes') })
    $clearButton.Add_Click({
        $loadedFiles.Clear()
        & $appendOutput.Invoke('Cleared loaded files.', $true)
    })

    $summaryButton.Add_Click({
        if (-not $latestResults) {
            & $appendOutput.Invoke('No results to summarise. Run an analysis first.', $false)
            return
        }
        $report = New-ReportText -Results $latestResults
        [System.Windows.Clipboard]::SetText($report)
        & $appendOutput.Invoke('Summary copied to clipboard.', $false)
    })

    $autoFixButton.Add_Click({
        if (-not $latestResults) {
            & $appendOutput.Invoke('Run an analysis before requesting auto-fix.', $false)
            return
        }
        Invoke-AutoFix -Results $latestResults
        & $appendOutput.Invoke('Auto-fix operations executed. Re-run analysis to verify state.', $false)
    })

    $window.ShowDialog() | Out-Null
}
#endregion GUI

function Show-FunctionCoverage {
    param(
        [Parameter(Mandatory)]
        [System.Collections.Generic.List[pscustomobject]]$Registry
    )

    $allNames = $Registry.Name
    $coverageList = @()
    foreach ($entry in $Registry) {
        $coverageList += "✅ $($entry.Name)"
    }

    $recommendations = @(
        'Integrate CI pipeline hook for automated execution.',
        'Add unit tests for each auto-fix routine.',
        'Implement real-time collaborative annotations.',
        'Provide REST API for remote triggering.'
    )

    return [pscustomobject]@{
        Coverage       = $coverageList
        Missing        = @('❌ IncidentResponsePlaybook 🔥')
        Recommendations = $recommendations
    }
}

function Invoke-UltimateDebugger {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string[]]$Path,

        [Parameter(Mandatory = $false)]
        [string]$PolicyPath,

        [Parameter(Mandatory = $false)]
        [switch]$SystemOnly,

        [Parameter(Mandatory = $false)]
        [switch]$SuperiorOnly,

        [Parameter(Mandatory = $false)]
        [switch]$KubernetesOnly,

        [Parameter(Mandatory = $false)]
        [switch]$NoGui,

        [Parameter(Mandatory = $false)]
        [switch]$AutoFix
    )

    $mode = 'All'
    if ($SystemOnly) { $mode = 'System' }
    elseif ($SuperiorOnly) { $mode = 'Superior' }
    elseif ($KubernetesOnly) { $mode = 'Kubernetes' }

    $policy = Get-CustomPolicy -Path $PolicyPath
    $results = $null

    if ($Path) {
        $results = Invoke-AllAnalyses -Paths $Path -Policy $policy -Mode $mode
        $report = New-ReportText -Results $results
        Write-Output $report
        if ($AutoFix) {
            Invoke-AutoFix -Results $results
        }
    }

    if (-not $NoGui) {
        Start-UltimateDebuggerGui -PolicyPath $PolicyPath
    }

    $coverage = Show-FunctionCoverage -Registry $script:AnalysisRegistry
    Write-Host 'Function Coverage Summary:' -ForegroundColor Cyan
    $coverage.Coverage | ForEach-Object { Write-Host $_ -ForegroundColor Green }
    $coverage.Missing | ForEach-Object {
        $color = if ($_ -match '🔥') { 'Yellow' } else { 'Red' }
        Write-Host $_ -ForegroundColor $color
    }
    Write-Host 'Future Enhancements:' -ForegroundColor Cyan
    foreach ($item in $coverage.Recommendations) {
        Write-Host " - $item" -ForegroundColor Gray
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    Invoke-UltimateDebugger -Path $Path -PolicyPath $PolicyPath -NoGui:$NoGui
}
'@

try {
    if ([string]::IsNullOrWhiteSpace($TargetPath)) {
        throw [System.ArgumentException]::new('TargetPath cannot be empty.')
    }

    $parent = Split-Path -Path $TargetPath -Parent
    if ($parent) {
        if (-not (Test-Path -LiteralPath $parent)) {
            Write-Info "Creating directory $parent"
            New-Item -ItemType Directory -Path $parent -Force | Out-Null
        }
    }

    if (Test-Path -LiteralPath $TargetPath) {
        if (-not $NoBackup) {
            $timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
            $backupPath = "$TargetPath.$timestamp.bak"
            Copy-Item -LiteralPath $TargetPath -Destination $backupPath -Force
            Write-Info "Existing file detected. Backup created at $backupPath"
        }
        else {
            Write-WarningMessage "Existing file will be overwritten without backup."
        }
    }

    $scriptContent | Set-Content -LiteralPath $TargetPath -Encoding UTF8
    Write-Success "Ultimate Production Debugger script written to $TargetPath"
    Write-InstallerSummary -Output $scriptContent

    if ($Launch) {
        Write-Info "Launching $TargetPath under current host."
        & $TargetPath
    }
}
catch {
    $err = $_
    $details = @(
        "INSTALLER ERROR: $($err.CategoryInfo.Category) : $($err.Exception.Message)",
        "TargetPath : $TargetPath",
        "FullyQualifiedErrorId : $($err.FullyQualifiedErrorId)",
        "ScriptStackTrace :",
        $err.ScriptStackTrace
    ) -join [Environment]::NewLine
    Write-Error $details
    exit 1
}
