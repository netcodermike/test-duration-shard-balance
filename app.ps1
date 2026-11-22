param([Parameter(Mandatory=$true, Position=0)][string] $InputPath)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
function Invoke-Analysis($data) {
    $count = [int]$data['shards']
    $tests = $data['tests']
    if ($count -lt 1 -or $count -gt 100 -or $tests -isnot [System.Collections.IDictionary]) { throw 'Enter 1 to 100 shards and a test map' }
    $seconds = [long[]]::new($count)
    $groups = @(
        for ($i=0; $i -lt $count; $i++) {
            @{ names = [System.Collections.Generic.List[string]]::new() }
        }
    )
    $sorted = $tests.Keys | Sort-Object -Property @{ Expression = { [long]$tests[$_] }; Descending = $true }, @{ Expression = { $_ } } -CaseSensitive
    foreach ($name in $sorted) {
        $duration = [long]$tests[$name]
        if ($duration -lt 0 -or [string]::IsNullOrWhiteSpace($name)) { throw 'Invalid duration or test name' }
        $next = 0
        for ($i=1; $i -lt $count; $i++) {
            if ($seconds[$i] -lt $seconds[$next]) { $next = $i }
        }
        $seconds[$next] += $duration
        $groups[$next].names.Add($name)
    }
    @{ groups = @(for ($i=0; $i -lt $count; $i++) { @{ seconds = $seconds[$i]; tests = $groups[$i].names.ToArray() } }) }
}

try {
    $payload = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json -AsHashtable
    if ($payload -isnot [System.Collections.IDictionary]) { throw 'Input must be a JSON object' }
    Invoke-Analysis $payload | ConvertTo-Json -Depth 30 -Compress
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 2
}
