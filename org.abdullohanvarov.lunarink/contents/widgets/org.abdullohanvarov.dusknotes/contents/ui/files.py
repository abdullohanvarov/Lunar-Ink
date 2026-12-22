import os, sys, json, datetime, tempfile, hashlib, stat, urllib.parse, configparser
from pathlib import Path
os.umask(0o077)
home=Path.home()
folder=home/'Documents/Notes'
cfg=home/'.config'
meta=cfg/'dusk-notes-index.json'
request=cfg/'dusk-notes-request.ini'
def put(path,data):
    with tempfile.NamedTemporaryFile(dir=path.parent,delete=False) as f:
        f.write(data)
        f.flush()
        os.fsync(f.fileno())
    os.replace(f.name,path)
def digest(data):
    return hashlib.sha256(data).hexdigest()
def pathof(name):
    if not name or Path(name).name!=name or not name.endswith('.txt'):
        raise ValueError()
    p=folder/name
    if p.is_symlink(): raise ValueError()
    return p
def fresh(timestamp):
    stem=datetime.datetime.fromtimestamp(timestamp/1000).strftime('Note %Y-%m-%d %H-%M-%S')
    i=1
    p=folder/(stem+'.txt')
    while os.path.lexists(p):
        i+=1
        p=folder/(stem+f' ({i}).txt')
    return p
def read(p):
    if not stat.S_ISREG(p.lstat().st_mode) or p.stat().st_size>2_000_000: raise ValueError()
    return p.read_bytes()
def run():
    folder.mkdir(parents=True,exist_ok=True)
    conf=configparser.RawConfigParser()
    conf.read(request)
    q=json.loads(urllib.parse.unquote(conf.get('General','payload')))
    state=json.loads(meta.read_text()) if meta.exists() else {'pins':[],'last':''}
    pins=state['pins']
    op=q['op']
    conflict=False
    if op=='migrate' and 'migrated' not in state:
        for old in sorted(q['notes'],key=lambda n:n['time']):
            p=fresh(old['time'])
            put(p,old['body'].encode())
            os.utime(p,(old['time']/1000,)*2)
            assert read(p).decode()==old['body']
            if old['pin']:pins.append(p.name)
            state['last']=p.name
        state['migrated']=len(q['notes'])
    if op in ('save','delete','select'):
        p=pathof(q['id']) if q['id'] else fresh(q['time'])
        if op=='save':
            data=q['body'].encode()
            if len(data)>2_000_000: raise ValueError()
            if q['id'] and (not p.exists() or digest(read(p))!=q['hash']):
                conflict=True
                p=fresh(q['time'])
            if not p.exists() or read(p)!=data:put(p,data)
            if q['pin'] and p.name not in pins:pins.append(p.name)
            if not q['pin'] and p.name in pins:pins.remove(p.name)
            state['last']=p.name
        elif op=='delete':
            if digest(read(p))!=q['hash']:raise ValueError()
            archive=folder/'.removed'
            archive.mkdir(exist_ok=True)
            if archive.is_symlink():raise ValueError()
            p.rename(archive/(str(q['time'])+'-'+p.name))
            if p.name in pins:pins.remove(p.name)
            state['last']=''
        else:state['last']=p.name
    notes=[]
    for p in folder.glob('*.txt'):
        if p.is_symlink() or p.name.startswith('.'):continue
        try:
            data=read(p)
            notes.append(dict(id=p.name,body=data.decode(),pin=p.name in pins,time=int(p.stat().st_mtime*1000),hash=digest(data)))
        except (ValueError,OSError):continue
    notes.sort(key=lambda n:-n['time'])
    if not any(n['id']==state['last'] for n in notes):state['last']=notes[0]['id'] if notes else ''
    if not meta.exists() or op!='load':put(meta,json.dumps(state).encode())
    print(json.dumps(dict(notes=notes,last=state['last'],conflict=conflict)))
run()
