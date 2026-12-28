from voices import *
for group,keys in [('g1',['12','12.7']),('g2',['28']),('other',['11.8','13']),('body',['16'])]:
 review(group,[(id,wavfile.read(next((root/'raw').glob('music-'+id+'s-*.wav')))[1].mean(1)) for id in keys])
