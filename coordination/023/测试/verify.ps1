param([string]$Tag='_v')
$ErrorActionPreference='Stop'
if($Tag -notmatch '^[a-zA-Z0-9_-]+$'){throw 'Invalid tag'}
$all=@('single','door','late','phone','trap','early','delay','walls','sms','exit','jam')
$expected=@('single','door','phone','trap','early','walls','sms','gaze')
$source=$null
$total=0;$count=0;$cases=0;$saved=0;$monitors=0;$rows=0
foreach($rate in 30,60){
    $casesAtRate=$all
    if($rate -eq 30){$casesAtRate=$all+@('gaze')}
    foreach($suite in $casesAtRate){
        $id="${suite}_${rate}${Tag}"; $dir=Join-Path $PSScriptRoot $id
        $log=Get-Content -LiteralPath "$dir/events.log" -Encoding utf8
        $fingerprint=Get-Content -LiteralPath "$dir/fingerprint.log" -Encoding utf8
        if(-not $source){$source=$fingerprint}
        if($fingerprint.Count -ne 9 -or (Compare-Object $source $fingerprint)){throw "fingerprint mismatch $id"}
        if(($log[-1] -notmatch '^END checks_failed=0 issues_reproduced=(\d+) frames=(\d+)$') -or ($log -match '^(ABORT|CHECK \w+ FAIL |.*ERROR:)') -or (Get-Item -LiteralPath "$dir/stderr.log").Length -ne 0){throw "run failed or incomplete $id"}
        if(-not ($log -match 'OK isolated slot .*[/\\]'+[regex]::Escape($id)+'[/\\].+\.cfg\.log$')){throw "missing slot check $id"}
        $checks=@($log -match '^CHECK .* OK ').Count; $obs=@($log -match '^REPRO .* YES ').Count
        $snapshots=@(Get-ChildItem -LiteralPath $dir -File -Filter '*.cfg.log')
        if($snapshots.Count -ne [int]($suite -in $expected)){throw "unexpected checkpoint count $id"}
        if($snapshots.Count){
            $state=Get-Content -LiteralPath $snapshots[0].FullName -Raw -Encoding utf8
            $retries=[int]($suite -eq 'sms');$escapes=[int]($suite -eq 'door');$seen=if($escapes){'true'}else{'false'}
            foreach($fragment in @('"chapter": 2',('"phone_retries": '+$retries),('"phone_escapes": '+$escapes),('"phone_seen": '+$seen))){
                if(-not $state.Contains($fragment)){throw "checkpoint mismatch $id $fragment"}
            }
            $saved++
        }
        $timeline=Import-Csv -LiteralPath "$dir/timeline.csv" -Encoding utf8
        if($timeline.Count -lt 5 -or ($timeline | Where-Object { [int]$_.frame -lt 0 })){throw "bad timeline $id"}
        if($suite -eq 'trap'){
            $hold=@($timeline | Where-Object { [double]$_.secret_s -ge 48.2 -and [double]$_.secret_s -le 78.16 })
            if($hold.Count -lt 100 -or @($hold.grandma | Sort-Object -Unique).Count -ne 1 -or ($hold | Where-Object { $_.state -ne 'return' -or $_.open -ne 'false' })){throw "return observation changed $id"}
        }
        $rows+=$timeline.Count;$total+=$checks;$monitors+=$obs;$count++
        "$id checks=$checks observed=$obs rows=$($timeline.Count) saves=$($snapshots.Count)"
    }
}
"Verified $count runs, $total setup/route checks, $monitors observed conditions, $saved independent chapter-2 snapshots, $rows timeline rows. Equal fingerprints, empty stderr."
