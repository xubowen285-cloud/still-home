param([string]$Tag='_dev')
$ErrorActionPreference='Stop'
if ($Tag -notmatch '^_[a-zA-Z0-9_-]+$'){throw 'Invalid tag'}
$bad=@();$source=$null;$checked=0;$count=0;$saved=0;$timelineRows=0;$stale=0
foreach($fps in 30,60){
    foreach($case in 'flank','road','west','east','stand','late','double','sms','redial'){
        $id="023_${case}_${fps}${Tag}"
        $dir=Join-Path $PSScriptRoot $id
        $log=Get-Content -LiteralPath "$dir/events.log" -Encoding utf8
        $fp=Get-Content -LiteralPath "$dir/fingerprint.log" -Encoding utf8
        if(-not $source){$source=$fp}
        if($fp.Count -ne 13 -or (Compare-Object $source $fp)){throw "fingerprint mismatch $id"}
        if(($log[-1] -notmatch '^END checks_failed=0 frames=\d+$') -or ($log -cmatch '^(ABORT|CHECK \w+ FAIL |.*ERROR:)')){throw "Incomplete or errors $id"}
        if(-not ($log -match 'version=0\.2\.3 physics=60') -or -not ($log -match ('OK isolated slot .*[/\\]'+[regex]::Escape($id)+'[/\\]'+$case+'\.cfg\.log$'))){throw "version or save isolation $id"}
        $stderr=Get-Content -LiteralPath "$dir/stderr.log" -Encoding utf8
        $errCount=@($stderr -match '^SCRIPT ERROR:').Count
        if((Get-Item -LiteralPath "$dir/stderr.log").Length -ne 0){
            $bad+=$id
            $engine=Get-Content -LiteralPath "$dir/engine.log" -Encoding utf8
            $seam=($engine | Select-String '^CHAPTER 2 ' | Select-Object -First 1).LineNumber
            $first=($engine | Select-String 'ERROR:' | Select-Object -First 1).LineNumber
            "ERROR $id chapter2_line=$seam first_error_line=$first n=$errCount first=$($stderr[0])"
        }
        $checks=@($log -match '^CHECK \w+ OK ').Count
        $snapshots=@(Get-ChildItem -LiteralPath $dir -File -Filter '*.cfg.log')
        if($snapshots.Count -ne [int]($case -in 'flank','road','west','sms','redial')){throw "unexpected checkpoint count $id"}
        if($snapshots.Count){
            $state=Get-Content -LiteralPath $snapshots[0].FullName -Raw -Encoding utf8
            $retries=[int]($case -eq 'sms');$escapes=[int]($case -eq 'west');$seen=if($escapes){'true'}else{'false'}
            foreach($fragment in @('"chapter": 2',('"phone_retries": '+$retries),('"phone_escapes": '+$escapes),('"phone_seen": '+$seen))){
                if(-not $state.Contains($fragment)){throw "checkpoint mismatch $id $fragment"}
            }
            if(-not ($log -match '^BOWL .*chapter=1 .*disk=false') -or -not ($log -match '^HALL .* transition pos=') -or -not ($log -match '^SEAM 2 ')){throw "hall evidence $id"}
            $saved++
        }
        $timeline=Import-Csv -LiteralPath "$dir/timeline.csv" -Encoding utf8
        if($timeline.Count -lt 5){throw "bad timeline $id"}
        if($case -in 'west','east','stand'){
            if(-not ($log -match 'ROUTE .* east=true .* street=true .* crossed_wall=false warning=true')){throw "NPC route evidence $id"}
            if($case -eq 'west' -and -not ($log -match 'OBS west cross_east_back .* return ')){throw "no return evidence $id"}
            if($case -eq 'west' -and -not ($log -match 'COVER west .*crouched=true visible_during_hide=false current=return')){throw "cover evidence $id"}
            if($case -ne 'west' -and -not ($log -match 'COVER .*visible_during_hide=true current=caught')){throw "exposure evidence $id"}
        }
        $problem=@($log -match '^REPRO \w+ YES ').Count
        $stale+=$problem;$timelineRows+=$timeline.Count;$checked+=$checks;$count++
        "$id checks=$checks staleHint=$problem rows=$($timeline.Count) saves=$($snapshots.Count)"
    }
}
"Inspected $count runs, $checked route checks, $stale runs with the same stale gate hint, $saved isolated chapter-2 checkpoints, $timelineRows timeline rows. First-chapter fingerprints consistent. Runs with stderr=$($bad.Count)."
if ($bad.Count){throw "Integration errors: $bad"}
