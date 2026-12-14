param([Parameter(Mandatory=$true, Position=0)][string] $InputPath)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
function Read-Whole($value, [string] $Label, [long] $Minimum, [long] $Maximum) {
    $integer = $value -is [long] -or $value -is [int] -or ($value -is [double] -and
        [double]::IsFinite($value) -and $value -eq [Math]::Truncate($value) -and $value -lt [Math]::Pow(2, 63))
    if (!$integer -or $value -lt $Minimum -or $value -gt $Maximum) {
        throw "$Label must be a whole JSON number from $Minimum to $Maximum"
    }
    [long] $value
}

function Write-Seconds([decimal] $Seconds) {
    if ($Seconds -le [long]::MaxValue) { return [long]$Seconds }
    $Seconds
}

function Invoke-Analysis($data) {
    $count = [int](Read-Whole $data['shards'] 'shards' 1 100)
    $tests = $data['tests']
    if ($tests -isnot [System.Collections.IDictionary]) { throw 'Enter a test map' }
    $seconds = [decimal[]]::new($count)
    $groups = @(
        for ($i=0; $i -lt $count; $i++) {
            @{ names = [System.Collections.Generic.List[string]]::new() }
        }
    )
    foreach ($name in $tests.Keys) {
        if ([string]::IsNullOrWhiteSpace($name)) { throw 'Test names must be nonempty' }
        $null = Read-Whole $tests[$name] "Duration for $name" 0 ([long]::MaxValue)
    }
    $sorted = $tests.Keys | Sort-Object -Property @{ Expression = { $tests[$_] }; Descending = $true }, @{ Expression = { $_ } } -CaseSensitive
    foreach ($name in $sorted) {
        $duration = [long]$tests[$name]
        $next = 0
        for ($i=1; $i -lt $count; $i++) {
            if ($seconds[$i] -lt $seconds[$next]) { $next = $i }
        }
        $seconds[$next] += $duration
        $groups[$next].names.Add($name)
    }
    $maximum = $minimum = $seconds[0]
    foreach ($value in $seconds) {
        $maximum = [Math]::Max($maximum, $value)
        $minimum = [Math]::Min($minimum, $value)
    }
    @{
        groups = @(for ($i=0; $i -lt $count; $i++) {
            @{ seconds = Write-Seconds $seconds[$i]; tests = $groups[$i].names.ToArray() }
        })
        estimatedWallSeconds = Write-Seconds $maximum
        spreadSeconds = Write-Seconds ($maximum - $minimum)
    }
}

try {
    $payload = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json -AsHashtable
    if ($payload -isnot [System.Collections.IDictionary]) { throw 'Input must be a JSON object' }
    Invoke-Analysis $payload | ConvertTo-Json -Depth 30 -Compress
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 2
}
