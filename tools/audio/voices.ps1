$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null=[Windows.Media.SpeechSynthesis.SpeechSynthesizer,Windows.Media.SpeechSynthesis,ContentType=WindowsRuntime]
$null=[Windows.Media.SpeechSynthesis.SpeechSynthesisStream,Windows.Media.SpeechSynthesis,ContentType=WindowsRuntime]
$asTask=[System.WindowsRuntimeSystemExtensions].GetMethods()|Where-Object {$_.Name -eq 'AsTask' -and $_.IsGenericMethod -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'}|Select-Object -First 1
$cast=$asTask.MakeGenericMethod([Windows.Media.SpeechSynthesis.SpeechSynthesisStream])
function Write-Utterance([string]$name,[string]$voice,[string]$text) {
  $synth=[Windows.Media.SpeechSynthesis.SpeechSynthesizer]::new()
  $synth.Voice=[Windows.Media.SpeechSynthesis.SpeechSynthesizer]::AllVoices|Where-Object DisplayName -Match $voice | Select-Object -First 1
  $xml='<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" xml:lang="zh-CN">'+$text+'</speak>'
  $task=$cast.Invoke($null,@($synth.SynthesizeSsmlToStreamAsync($xml)))
  $task.Wait()
  $data=$task.Result
  $inputStream=[System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($data)
  $target=[IO.File]::Create("$PSScriptRoot\originals\$name.wav")
  try {$inputStream.CopyTo($target)}finally{$target.Dispose();$inputStream.Dispose();$synth.Dispose()}
}
Write-Utterance 'grandma_a' 'Huihui' '<prosody rate="-14%" pitch="-3%">回来啦！</prosody>'
Write-Utterance 'grandma_b' 'Huihui' '<prosody rate="-12%" pitch="+1%">饿不饿？</prosody>'
Write-Utterance 'father' 'Kangkang' '<prosody rate="-4%" pitch="-7%">她看见你打电话了吗？</prosody>'
Write-Utterance 'father_a' 'Kangkang' '<prosody rate="-4%" pitch="-5%">先别让她知道。</prosody>'
Write-Utterance 'father_b' 'Kangkang' '<prosody rate="-16%" pitch="-6%">你就当</prosody>'
Write-Utterance 'father_c' 'Kangkang' '<prosody rate="-10%" pitch="-8%">什么都没看见。</prosody>'
