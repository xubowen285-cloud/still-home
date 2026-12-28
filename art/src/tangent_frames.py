"""Complete tangent frames on bevel corners where UV triangles collapse."""
import numpy as np,json,struct,sys
from pathlib import Path

def repair(path):
    raw=bytearray(path.read_bytes()); end=20+struct.unpack_from('<I',raw,12)[0]
    doc=json.loads(raw[20:end].decode('utf8'))
    def view(idx,width):
        a=doc['accessors'][idx]; v=doc['bufferViews'][a['bufferView']]
        assert a['componentType']==5126
        return np.ndarray((a['count'],width),dtype='<f4',buffer=raw,offset=end+8+v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',4*width),4))
    fixed=0
    for mesh in doc['meshes']:
        for item in mesh['primitives']:
            attr=item['attributes']
            if 'TANGENT' not in attr:continue
            t=view(attr['TANGENT'],4); bad=np.linalg.norm(t[:,:3],axis=1)<1.e-5
            if not bad.any():continue
            n=view(attr['NORMAL'],3)[bad]
            # Project the least aligned cardinal axis onto each tangent plane.
            axis=np.eye(3)[np.argmin(np.abs(n),axis=1)]
            tangent=axis-(axis*n).sum(axis=1,keepdims=True)*n
            t[bad,:3]=tangent/np.linalg.norm(tangent,axis=1,keepdims=True)
            fixed+=int(bad.sum())
    if fixed:
        tmp=path.with_suffix('.tangent.tmp');tmp.write_bytes(raw);tmp.replace(path)
    print(path.name,'completed tangent frames:',fixed,flush=True)
if __name__=='__main__':
    for name in sys.argv[1:]:repair(Path(name))
