"""Read-only QA for 回老家. Run via a Python environment with bpy 4.5 and Pillow.

Each GLB is parsed independently, passed to the local Khronos validator and
reimported into its own empty Blender process. No rendering, saving Blender
files, or writes under models/. Exit code 1 means at least one failed check.
"""
from __future__ import annotations

import csv
import hashlib
import io
import json
import os
import shutil
import struct
import subprocess
import sys
import traceback
import unicodedata
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
QA = ROOT / 'qa'
DETAIL = QA / 'audit'
ASSETS = ('homestead', 'grandma', 'hero')
HALL = ('A01_HallBase', 'A06_OpenDoor-1', 'A06_OpenDoor1', 'B01_Kitchen',
        'C03_Gate-1', 'C03_Gate1', 'C04_SlideBolt', 'H_CRT_television', 'H_CRT_screen',
        'H_CRT_power', 'H_Portrait_replaceable', 'H_Coffin_body', 'H_Mended_bamboo_chair',
        'F_井泵_铁铸筒', 'F_柴灶_土坯与炉门', 'P01_Bicycle')
RIG = ('root', 'spine', 'chest', 'neck', 'head') + tuple(
    f'{joint}.{side}' for side in ('L', 'R')
    for joint in ('clavicle', 'arm', 'forearm', 'hand', 'thigh', 'shin', 'foot'))
# One representative per use. Wheels, door leaves, switches on a radio, the
# television screen and the photograph inside a frame are not extra props.
DETAILS = {
    '老式自行车':'P01_Bicycle', '咸菜坛':'P02_PickleJar', '竹梯':'P03_BambooLadder',
    '门前布鞋':'P04_PorchShoes', '鞋刷':'P05_ShoeBrush', '盘卷水管':'P06_CoiledHose',
    '铁簸箕':'P07_Dustpan', '竹筛':'P08_OldSieve', '落水管':'P09_Rainspout',
    '门廊电灯开关':'P10_PorchSwitch', '村路界桩':'P11_StreetMilestone',
}
FIXTURES = {'春联':'A07_SpringPaper','搪瓷罩吊灯':'A08_PorchLamp','电表箱':'A09_Meter',
            '院门插闩':'C04_SlideBolt','门牌':'C05_GateSign'}
OUTDOOR = ('F_手压井','F_井泵','F_青苔','F_红边搪瓷','F_镀锌','F_秋收','F_柴堆',
           'F_竹匾','F_秋晒','F_高粱','F_铁锹','F_锄头','F_斗笠')


def dump(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2, allow_nan=False)+'\n',encoding='utf-8')


def rel(path):
    return path.relative_to(ROOT).as_posix()


def model(name):
    if name not in ASSETS:
        raise ValueError(name)
    return ROOT/'models'/(name+'.glb')


def bpy_worker(name):
    import bpy
    import numpy as np
    bpy.ops.wm.read_factory_settings(use_empty=True)
    assert not bpy.context.scene.objects
    if bpy.ops.import_scene.gltf(filepath=str(model(name)), bone_heuristic='BLENDER',
                                 disable_bone_shape=True, import_pack_images=True) != {'FINISHED'}:
        raise RuntimeError('Blender import failed')
    bpy.context.view_layer.update()
    scene = bpy.context.scene
    errors=[]
    bounds={}
    meshes={}
    rig={}
    imported_images=[]
    missing_uv=[]
    unbound=[]
    invalid=[]
    # World positions of rest-pose mesh vertices. Raw bounds avoid exaggerating
    # extents by transforming the eight corners of the local bounding box.
    def vec(a):return np.round(a,6).tolist()
    def box(low,high):return {'min':vec(low),'max':vec(high),'size':vec(high-low)}
    for ob in scene.objects:
        if ob.type=='ARMATURE':
            rig[ob.name]=[b.name for b in ob.data.bones]
            continue
        if ob.type!='MESH':continue
        mesh=ob.data
        count=len(mesh.vertices)
        if not count:
            errors.append(f'空网格 {ob.name}');continue
        xyz=np.empty(count*3,dtype='f')
        mesh.vertices.foreach_get('co',xyz)
        world=np.asarray(ob.matrix_world,dtype=np.float64)
        pts=xyz.reshape((-1,3)) @ world[:3,:3].T+world[:3,3]
        if not np.isfinite(pts).all():
            errors.append(f'非有限坐标 {ob.name}');continue
        bounds[ob.name]=box(pts.min(axis=0),pts.max(axis=0))
        # Validate a temporary **copy** only. The imported object is untouched.
        temp=mesh.copy()
        if temp.validate(verbose=False,clean_customdata=False):invalid.append(ob.name)
        bpy.data.meshes.remove(temp)
        if not mesh.uv_layers:missing_uv.append(ob.name)
        skeleton=[m.object.name for m in ob.modifiers if m.type=='ARMATURE' and m.object]
        if name!='homestead' and not skeleton:unbound.append(ob.name)
        meshes[ob.name]={'vertices':count,'triangles':len(mesh.loop_triangles),'uv_layers':len(mesh.uv_layers),
                         'rigs':skeleton,'vertex_groups':len(ob.vertex_groups)}
    if invalid:errors.append(f'Blender 网格检查需要修复 {len(invalid)} 个网格')
    if unbound:errors.append(f'{len(unbound)} 个角色网格未关联骨架')
    for im in bpy.data.images:
        if im.type!='IMAGE':continue
        size=list(im.size)
        imported_images.append({'name':im.name,'size':size,'packed':bool(im.packed_file)})
        if min(size)==0:errors.append('Blender 图像读取失败 '+im.name)
    if not bounds:raise RuntimeError('No mesh bounds')
    bbox=box(np.min([v['min'] for v in bounds.values()],axis=0),np.max([v['max'] for v in bounds.values()],axis=0))
    result={'version':bpy.app.version_string,'fresh_process':True,'source':rel(model(name)),
            'objects':len(scene.objects),'mesh_count':len(meshes),'vertices':sum(m['vertices'] for m in meshes.values()),
            'triangles':sum(m['triangles'] for m in meshes.values()),'world_bounds_m_z_up':bbox,
            'materials':len(bpy.data.materials),'image_count':len(imported_images),'armatures':rig,
            'unbound_meshes':unbound,'no_uv_layers':missing_uv,'invalid_meshes':invalid,'errors':errors,
            'mesh_details':meshes,'mesh_bounds_m_z_up':bounds,'images':imported_images}
    dump(DETAIL/(name+'.blender.json'),result)


def reimport(name):
    log=DETAIL/(name+'.import.log')
    env={**os.environ,'OPENBLAS_NUM_THREADS':'1','OMP_NUM_THREADS':'1','MKL_NUM_THREADS':'1',
         'PYTHONUTF8':'1','CUDA_VISIBLE_DEVICES':''}
    with log.open('wb') as fout:
        cp=subprocess.run([sys.executable,'-X','utf8',str(Path(__file__).resolve()),'--reimport',name],
                          cwd=ROOT,env=env,stdout=fout,stderr=subprocess.STDOUT,timeout=600)
    if cp.returncode:
        raise RuntimeError(f'独立 Blender 进程退出码 {cp.returncode}，见 {rel(log)}')
    path=DETAIL/(name+'.blender.json')
    data=json.loads(path.read_text(encoding='utf-8'))
    data['details']=rel(path)
    return data


NODE_CHECK = '''
const fs=require('fs');
const [modulePath,asset,save]=process.argv.slice(1);
const validator=require(modulePath);
const data=fs.readFileSync(asset);
validator.validateBytes(data,{
 uri:require('path').basename(asset),maxIssues:0,writeTimestamp:false
}).then(out=>fs.writeFileSync(save,JSON.stringify(out,null,2)+'\\n'))
  .catch(e=>{console.error(e);process.exitCode=1;});
'''


def validate_khronos(name):
    local=Path.home()/'.cache/huijia-3d/node_modules/gltf-validator'
    path=DETAIL/(name+'.khronos.json')
    node=shutil.which('node')
    if not node:raise FileNotFoundError('找不到 Node.js')
    cp=subprocess.run([node,'-e',NODE_CHECK,str(local) if local.exists() else 'gltf-validator',
                       str(model(name)),str(path)],cwd=ROOT,capture_output=True,timeout=360)
    if cp.returncode:raise RuntimeError(cp.stderr.decode('utf-8','replace')[-950:])
    data=json.loads(path.read_text(encoding='utf-8'));issues=data['issues'];messages=issues['messages']
    codes=Counter(row['code'] for row in messages)
    return {'version':data['validatorVersion'],'report':rel(path),'errors':issues['numErrors'],
            'warnings':issues['numWarnings'],'infos':issues['numInfos'],'hints':issues['numHints'],
            'truncated':issues['truncated'],'by_code':dict(codes),
            'examples':[next(x for x in messages if x['code']==c) for c in codes],
            'info':{k:v for k,v in data.get('info',{}).items() if k!='resources'}}


def parse_glb(path):
    with path.open('rb') as f:
        raw=f.read(12);magic,version,total=struct.unpack('<4sII',raw)
        if magic!=b'glTF' or version!=2 or total!=path.stat().st_size:
            raise ValueError('GLB 文件头或长度异常')
        h=hashlib.sha256(raw);chunks=[]
        while f.tell()<total:
            head=f.read(8);n,tag=struct.unpack('<I4s',head);blob=f.read(n)
            if n%4 or len(blob)!=n:raise ValueError('GLB 分块未对齐或内容不全')
            h.update(head);h.update(blob);chunks.append((tag,blob))
    if [k for k,v in chunks]!=[b'JSON',b'BIN\x00']:
        raise ValueError('要求单独的 JSON 和 BIN 块，实际分块不符')
    d=json.loads(chunks[0][1]);binary=memoryview(chunks[1][1]);buf=d['buffers']
    if len(buf)!=1 or 'uri' in buf[0] or not 0<=len(binary)-buf[0]['byteLength']<=3:
        raise ValueError('缓冲区未内嵌或长度错误')
    for idx,v in enumerate(d['bufferViews']):
        if v['buffer']!=0 or v.get('byteOffset',0)<0 or v.get('byteOffset',0)+v['byteLength']>buf[0]['byteLength']:
            raise ValueError(f'bufferViews[{idx}] 越界')
    return d,binary,h.hexdigest()


def images_and_materials(d,binary,errors):
    from PIL import Image
    images=[];missing=[]
    for i,img in enumerate(d.get('images',[])):
        label=img.get('name',str(i));info={'index':i,'name':label,'mime':img.get('mimeType')}
        try:
            view=d['bufferViews'][img['bufferView']];a=view.get('byteOffset',0)
            dat=binary[a:a+view['byteLength']]
            with Image.open(io.BytesIO(dat)) as im:
                im.load();size=list(im.size);fmt=im.get_format_mimetype()
                if fmt and fmt!=info['mime']:raise ValueError(f'文件类型 {fmt} 与 MIME 声明不一致')
            info.update(size=size,bytes=len(dat))
        except Exception as exc:
            missing.append(label);info['error']=str(exc);errors.append(f'图像缺失或无法解码 {label}: {exc}')
        images.append(info)
    counts=Counter('×'.join(map(str,i['size'])) for i in images if 'size'in i)
    materials=[];covered=Counter()
    for index,m in enumerate(d.get('materials',[])):
        p=m.get('pbrMetallicRoughness',{});slots={}
        for role,target in (('base',p.get('baseColorTexture')),('mr',p.get('metallicRoughnessTexture')),
                            ('normal',m.get('normalTexture')),('ao',m.get('occlusionTexture')),
                            ('emissive',m.get('emissiveTexture'))):
            if target is None:continue
            t=d['textures'][target['index']];ii=t['source'];img=images[ii]
            slots[role]={'image_index':ii,'size':img.get('size',[])}
            covered[role]+=1
        trio=all(k in slots for k in ('base','mr','normal'))
        if trio:covered['base_mr_normal']+=1
        if trio and 'ao' in slots:covered['base_mr_normal_ao']+=1
        if trio and all(min(slots[k]['size'] or [0])>=2048 for k in ('base','mr','normal')):
            covered['base_mr_normal_2k']+=1
        materials.append({'name':m.get('name',str(index)),'textures':slots,'alpha_mode':m.get('alphaMode','OPAQUE')})
    return {'embedded_images':len(images)-len(missing),'missing_or_unreadable':missing,'resolution_histogram':dict(counts),
            'material_count':len(materials),'material_coverage':dict(covered),
            'no_base_color_map':[m['name'] for m in materials if 'base' not in m['textures']],
            'images':images,'materials':materials}


def geometry(d,name,errors):
    nodes=d['nodes'];names=[n.get('name',f'#{i}') for i,n in enumerate(nodes)]
    meshes=d.get('meshes',[]);acc=d['accessors'];triangles=[];verts=[];missing_bind=[]
    counts=Counter();not_triangles=[];missing_tangent=[]
    for i,mesh in enumerate(meshes):
        ntri=nv=0
        for p in mesh['primitives']:
            attr=p['attributes'];num=acc[attr['POSITION']]['count'];nv+=num
            index_count=acc[p['indices']]['count'] if 'indices' in p else num
            mode=p.get('mode',4);counts['primitives']+=1
            if mode==4:ntri+=index_count//3
            elif mode in (5,6):ntri+=max(index_count-2,0)
            else:not_triangles.append(i)
            if 'material' in p:
                if ('normalTexture' in d['materials'][p['material']] and 'TANGENT' not in attr):missing_tangent.append(i)
            else:counts['no_material']+=1
            for ch in ('NORMAL','TANGENT','TEXCOORD_0','WEIGHTS_0','JOINTS_0'):
                if ch in attr:counts[ch]+=1
        triangles.append(ntri);verts.append(nv)
    by_node={i:triangles[n['mesh']] for i,n in enumerate(nodes) if 'mesh'in n}
    reachable=set();todo=list(d['scenes'][d.get('scene',0)]['nodes'])
    while todo:
        i=todo.pop()
        if i not in reachable:reachable.add(i);todo.extend(nodes[i].get('children',[]))
    active=sorted(reachable.intersection(by_node))
    dup=[k for k,v in Counter(names).items() if v>1]
    if dup:errors.append(f'重复节点名 {dup[:8]}')
    required=HALL if name=='homestead' else tuple(name+'_'+s for s in ('rig','face_neck','hands','eyes'))+RIG
    # The granny's detailed hair and trousers are separate skinned parts.
    # Keep named checks for both the earlier single-part and current GLBs.
    if name!='homestead':
        hair=(name+'_hair',) if name+'_hair' in names else ('Inner hair volume','Low tucked chignon')
        legs=(name+'_trousers',) if name+'_trousers' in names else ('Twill trousers.L','Twill trousers.R')
        required+=hair+legs
    keys={key:({'index':names.index(key),'present':True,'active':names.index(key) in reachable,
                'triangles':by_node.get(names.index(key),0)} if key in names else {'present':False}) for key in required}
    missing_keys=[k for k,v in keys.items() if not v.get('active')]
    if missing_keys:errors.append(f'缺关键节点 {missing_keys}')
    skins=[];all_bones=set()
    for j,s in enumerate(d.get('skins',[])):
        bones=[names[k] for k in s['joints']];all_bones.update(bones)
        inverse=acc[s['inverseBindMatrices']]['count'] if 'inverseBindMatrices' in s else None
        if inverse is not None and inverse!=len(bones):errors.append('逆绑定矩阵数量不匹配')
        skins.append({'index':j,'joints':len(bones),'names':bones,'inverse_bind_matrices':inverse,
                      'mesh_nodes':sum(1 for n in nodes if n.get('skin')==j)})
    if name!='homestead':
        missing_bones=sorted(set(RIG)-all_bones)
        if missing_bones:errors.append(f'骨架缺关键骨骼 {missing_bones}')
        for i in active:
            n=nodes[i];primitives=meshes[n['mesh']]['primitives']
            if 'skin' not in n or any(not {'JOINTS_0','WEIGHTS_0'}<=set(p['attributes']) for p in primitives):
                missing_bind.append(names[i])
        if missing_bind:errors.append(f'{len(missing_bind)} 个角色网格缺失权重或骨骼索引')
    return {'nodes':len(nodes),'active_nodes':len(reachable),'mesh_nodes':len(active),'unique_meshes':len(meshes),
            'triangles':sum(by_node[i] for i in active),'unique_mesh_triangles':sum(triangles),
            'position_attribute_vertices':sum(verts),'primitives':dict(counts),'non_triangle_meshes':sorted(set(not_triangles)),
            'normal_mapped_primitives_without_tangents':len(missing_tangent),'duplicate_node_names':dup,
            'key_nodes':keys,'skins':skins,'joint_count':len(all_bones),'missing_bindings':missing_bind,
            'animation_count':len(d.get('animations',[]))},(nodes,names,by_node,reachable)


def inventory(info,errors):
    nodes,names,by_node,reachable=info
    entries=[];skipped=[];seen_category={};seen_node={};used_meshes={}
    def unique(label):return ''.join(unicodedata.normalize('NFKC',label).split()).casefold()
    def subtree(idx):
        todo=[idx];visited=set()
        while todo:
            k=todo.pop()
            if k not in visited:visited.add(k);todo.extend(nodes[k].get('children',[]))
        return sorted(visited.intersection(by_node))
    def add(category,node,source,zone,kind):
        label=unique(category)
        indices=[i for i,n in enumerate(names) if n==node]
        mesh_nodes=subtree(indices[0]) if len(indices)==1 else []
        mesh_ids={nodes[k]['mesh'] for k in mesh_nodes}
        same=seen_category.get(label) or seen_node.get(node)
        if mesh_ids and mesh_ids<=used_meshes.keys():same=same or used_meshes[min(mesh_ids)]
        if same:
            skipped.append({'category':category,'representative':node,'same_as':same,'source':source});return
        status='通过'
        if not indices:status='缺节点'
        elif len(indices)>1:status='节点重名'
        elif indices[0] not in reachable:status='默认场景不可达'
        elif not mesh_nodes or not sum(by_node[k] for k in mesh_nodes):status='无实体网格'
        if status!='通过':errors.append(f'道具 {category} / {node} / {status}')
        else:
            seen_category[label]=category;seen_node[node]=category
            for k in mesh_ids:used_meshes[k]=category
        entries.append({'category':category,'representative':node,'zone':zone,'group':kind,'status':status,
                        'mesh_nodes':len(mesh_nodes),'triangles':sum(by_node[k] for k in mesh_nodes),'source':source})
    for key in ('hall','farm'):
        src=QA/key/'items.json'
        # Retain duplicate keys at input so they are visible in the exclusion log.
        pairs=json.loads(src.read_text(encoding='utf-8-sig'),object_pairs_hook=list)
        for item,node in pairs:
            zone='堂屋' if key=='hall' else ('院落' if node.startswith(OUTDOOR) else '灶房')
            add(item,node,rel(src),zone,'生活与丧仪道具')
    for item,node in DETAILS.items():
        zone='村路' if node.startswith('P11') else '院落与门廊'
        category='固定设施' if node.startswith(('P09','P10','P11')) else '日用与农具'
        add(item,node,'src/details.py',zone,category)
    for item,node in FIXTURES.items():add(item,node,'src/house.py','院门与门廊','固定设施')
    csvpath=ROOT/'道具清单.csv'
    columns=['zone','group','category','representative','status','mesh_nodes','triangles','source']
    with csvpath.open('w',encoding='utf-8-sig',newline='') as handle:
        out=csv.writer(handle)
        out.writerow(['序号','场景','分组','道具类别','代表节点（homestead.glb）','核验','代表节点子树网格数','代表节点子树三角面数','登记依据'])
        for index,row in enumerate(entries,1):out.writerow([index]+[row[k] for k in columns])
    passed=[row for row in entries if row['status']=='通过']
    return {'csv':rel(csvpath),'registered':len(entries),'unique_verified_types':len(passed),
            'unique_verified_nodes':len({row['representative'] for row in passed}),
            'by_zone':dict(Counter(row['zone'] for row in passed)),
            'by_group':dict(Counter(row['group'] for row in passed)),
            'by_source':dict(Counter(row['source'] for row in passed)),
            'excluded_duplicates':skipped,'items':entries,
            'method':'按用途人工归类，每类取一个代表节点。去重依据为规范化名称、节点名、已完整计入的子树网格。只计当前 GLB 默认场景可达且包含三角面的项目。车轮、屏幕、相片等部件不另计。表中三角面只对应代表节点及其子树，非整类数量。'}


def inspect(name):
    path=model(name);errors=[];warnings=[];props=None
    out={'source':rel(path),'errors':errors,'warnings':warnings}
    try:
        initial=path.stat();out['bytes']=initial.st_size
        d,binbuf,digest=parse_glb(path);out['sha256']=digest
        out['generator']=d['asset'].get('generator','');out['extensions_used']=d.get('extensionsUsed',[])
        out['textures']=images_and_materials(d,binbuf,errors);del binbuf
        out['geometry'],info=geometry(d,name,errors)
        if name=='homestead':props=inventory(info,errors)
        del info,d
    except Exception as exc:
        errors.append('GLB 结构检查失败 '+str(exc));out['parse_traceback']=traceback.format_exc()
    try:
        k=out['khronos']=validate_khronos(name)
        if k['errors']:errors.append(f"Khronos 校验发现 {k['errors']} 个错误")
        if k['warnings']:warnings.append(f"Khronos 校验有 {k['warnings']} 条警告，详见 {k['report']}")
        if k['truncated']:errors.append('Khronos 校验报告被截断')
    except Exception as exc:errors.append('Khronos 校验失败 '+str(exc))
    try:
        blender=reimport(name);errors.extend(blender['errors'])
        out['blender']={k:v for k,v in blender.items() if k not in ('mesh_details','mesh_bounds_m_z_up','images')}
        if 'geometry' in out:
            g=out['geometry']
            for label,source,actual in [('三角面',g['triangles'],blender['triangles']),
                                        ('网格节点',g['mesh_nodes'],blender['mesh_count'])]:
                if source!=actual:errors.append(f'重导入{label}不一致，JSON 为 {source}，Blender 为 {actual}')
            for key,data in g['key_nodes'].items():
                if key in blender['mesh_bounds_m_z_up']:data['bounds_m_z_up']=blender['mesh_bounds_m_z_up'][key]
            actual_bones={bone for arm in blender['armatures'].values() for bone in arm}
            raw_bones={bone for arm in g['skins'] for bone in arm['names']}
            if raw_bones!=actual_bones:errors.append(f'骨骼名称差异 {sorted(raw_bones^actual_bones)}')
        if 'textures'in out and blender['image_count']!=out['textures']['embedded_images']:
            warnings.append(f"GLB 内嵌 {out['textures']['embedded_images']} 张图，Blender 加载 {blender['image_count']} 张。请检查去重或未引用图像。")
    except Exception as exc:
        errors.append('重导入检查失败 '+str(exc));out['blender_traceback']=traceback.format_exc()
    if path.exists() and 'initial' in locals():
        final=path.stat()
        if (initial.st_size,initial.st_mtime_ns)!=(final.st_size,final.st_mtime_ns):errors.append('检查期间源文件发生变化，需要重跑')
    out['status']='failed' if errors else ('passed_with_warnings' if warnings else 'passed')
    return out,props


def main():
    DETAIL.mkdir(parents=True,exist_ok=True)
    report={'started_utc':datetime.now(timezone.utc).isoformat(),
            'scope':'只核对交付 GLB、贴图和登记清单。每个模型用全新 Blender 进程独立导入。未渲染，未在游戏引擎中运行。',
            'notes':[
                'Khronos 原始报告保留全部错误、警告和提示。警告单列，零错误不代表零警告。',
                '三角面按默认场景实例计算，顶点数取 glTF POSITION 属性计数和 Blender 重导入值两种口径。',
                '包围盒单位为米，使用 Blender 世界坐标，Z 轴向上，统计导入静置姿态网格，不计骨骼控制柄。',
                '2K 三贴图统计要求基础色、切线法线、金属度粗糙度各图两边均至少 2048 像素。AO 单独统计。',
                '图像检测核实内嵌数据能被逐张解码，不据此断言素材采集方式或主观画质。'],
            'models':{}}
    for name in ASSETS:
        print('Inspecting',name,flush=True)
        row,props=inspect(name);report['models'][name]=row
        if props is not None:report['props']=props
        print(name,row['status'],row['errors'],row['warnings'],flush=True)
    rows=report['models'].values()
    report['status']='failed' if any(v['errors'] for v in rows) else ('passed_with_warnings' if any(v['warnings'] for v in rows) else 'passed')
    report['finished_utc']=datetime.now(timezone.utc).isoformat()
    dump(QA/'audit.json',report)
    print('Audit:',report['status'],'Unique props:',report.get('props',{}).get('unique_verified_types'))
    return int(report['status']=='failed')


if __name__=='__main__':
    if len(sys.argv)==3 and sys.argv[1]=='--reimport':bpy_worker(sys.argv[2])
    else:sys.exit(main())
