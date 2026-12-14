param([Parameter(Mandatory=$true, Position=0)][string] $InputPath)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
function Read-Number($value, [string]$name) {
    if ($value -isnot [int] -and $value -isnot [long] -and $value -isnot [double]) {
        throw "$name must be a JSON number"
    }
    $number = [double]$value
    if (-not [double]::IsFinite($number)) { throw "$name must be finite" }
    return $number
}
function Read-WholeNumber($value, [string]$name, [long]$minimum, [long]$maximum) {
    $number = Read-Number $value $name
    if ($number -ne [Math]::Truncate($number) -or $number -lt $minimum -or $number -gt $maximum) {
        throw "$name must be a whole number between $minimum and $maximum"
    }
    return [long]$number
}

function Invoke-Analysis($data) {
    $year = Read-WholeNumber $data['year'] 'year' 1 9999
    $month = Read-WholeNumber $data['month'] 'month' 1 12
    $last = [string]::Equals($data['occurrence'], 'last', [StringComparison]::OrdinalIgnoreCase)
    $occurrence = if (!$last) { Read-WholeNumber $data['occurrence'] 'occurrence' 1 5 }
    $weekdays = @('Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday')
    $matched = @($weekdays | Where-Object {
        [string]::Equals($_, $data['weekday'], [StringComparison]::OrdinalIgnoreCase)
    })
    if ($data['weekday'] -isnot [string] -or !$matched.Count) {
        throw 'weekday must be an English weekday name'
    }
    $weekday = [DayOfWeek][Enum]::Parse([DayOfWeek], $matched[0])
    $first = [DateTime]::new($year, $month, 1)
    $culture = [Globalization.CultureInfo]::InvariantCulture
    $ordinal = if ($last) { 'last' } else { @('first', 'second', 'third', 'fourth', 'fifth')[$occurrence - 1] }
    $label = $first.ToString('MMMM yyyy', $culture)
    $question = "What date is the $ordinal $weekday of ${label}?"
    $result = [ordered]@{ question = $question }
    if (-not $data.Contains('answer')) { return $result }

    $guess = $data['answer']
    $parsed = [DateTime]::MinValue
    $isNone = [string]::Equals($guess, 'none', [StringComparison]::Ordinal)
    $isDate = $guess -is [string] -and $guess -cmatch '\A[0-9]{4}-[0-9]{2}-[0-9]{2}\z' -and
        [DateTime]::TryParseExact($guess, 'yyyy-MM-dd', $culture, [Globalization.DateTimeStyles]::None, [ref]$parsed)
    if (!$isNone -and !$isDate) {
        throw 'answer must be a Gregorian date in yyyy-MM-dd format or none'
    }
    $offset = ([int]$weekday - [int]$first.DayOfWeek + 7) % 7
    $firstMatching = 1 + $offset
    $daysInMonth = [DateTime]::DaysInMonth($year, $month)
    $day = if ($last) {
        $firstMatching + 7 * [Math]::Floor(($daysInMonth - $firstMatching) / 7)
    } else { $firstMatching + 7 * ($occurrence - 1) }
    $solution = 'none'
    if ($day -le $daysInMonth) {
        $solution = $first.AddDays($day - 1).ToString('yyyy-MM-dd', $culture)
    }
    $result['correct'] = [string]::Equals($guess, $solution, [StringComparison]::Ordinal)
    $result['solution'] = $solution
    return $result
}

try {
    $payload = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json -AsHashtable
    if ($payload -isnot [System.Collections.IDictionary]) { throw 'Input must be a JSON object' }
    Invoke-Analysis $payload | ConvertTo-Json -Depth 30 -Compress
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 2
}
