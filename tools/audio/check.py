from pathlib import Path
import wave,numpy as np
root=Path(__file__).resolve().parent
out=root.parents[1]/'game'/'audio'
lines=['# 第一章试玩音频','', '本目录存放首版可用的语音与音效，以及复建脚本。游戏内路径为 `res://audio/`。所有文件为 32000 Hz、单声道、PCM16 WAV，适合按场景定位播放。','', '## 来源与复建','', '- 奶奶使用 Windows 本机 Microsoft Huihui 中文合成语音，父亲使用 Microsoft Kangkang。由 `voices.ps1` 生成干声，存放在 `originals/`。可用 Windows PowerShell 运行，无需联网。两种合成语音均为内部试玩占位，公开发布前应替换为正式授权的配音。','- `build.py` 使用 NumPy、SciPy 和固定随机种子生成脚步、环境、电话和道具声效，为奶奶调整音高及室内早期反射，为父亲加入窄频通话效果和停顿。不含配乐。运行 `build.py` 会覆盖 `game/audio/` 下本脚本的同名文件。','- 院落、灶火文件首尾已交叉混合，播放时启用循环。其余声音单次播放，脚步与切菜采用多变体。院外犬声因音频未能保存，未纳入本批。','- 检查 WAV 解码、声道、时长和峰值，尚未进行真人试听。','', '## 音频清单','', '| 游戏路径 | 秒 | 峰值 dBFS | 用途或对白 |','| --- | ---: | ---: | --- |']
labels={'grandma':'奶奶「回来啦，饿不饿？」','father':'父亲「她看见你打电话了吗？」','father2':'父亲「先别让她知道。你就当……什么都没看见。」','gate':'院门松闩和转轴吱响','step':'水泥地脚步','chop':'切菜刀落在木砧板上','fire':'灶膛火声，循环','yard':'秋风与虫鸣，循环','buzz':'手机两次振动','dial':'拨号与回铃','connect':'电话接通','hangup':'挂断短音'}
for file in sorted(out.glob('*.wav')):
    label=labels.get(file.stem.rstrip('1234')) if file.stem!='father2' else labels['father2']
    if not label: continue
    with wave.open(str(file),'rb') as fp:
        assert (fp.getnchannels(),fp.getsampwidth(),fp.getframerate())==(1,2,32000)
        x=np.frombuffer(fp.readframes(fp.getnframes()),dtype='<i2').astype(float)/32768
        assert .01<max(abs(x))<.99 and len(x)==fp.getnframes()
        if file.stem in ('fire','yard'):print(file.name, 'seam/std', abs(x[-1]-x[0])/np.std(np.diff(x)))
        lines.append('| `res://audio/%s` | %.3f | %.1f | %s |'%(file.name,len(x)/32000,20*np.log10(max(abs(x))),label))
(root/'README.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
print(len([s for s in lines if s.startswith('| `res:')]),'checked')
