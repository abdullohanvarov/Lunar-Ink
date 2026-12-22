"""Install only on matching versions of Plasma's tray and battery applets."""
import hashlib,json,shutil
from pathlib import Path

def install_tray(data,backup):
    root=data/'plasma/plasmoids'
    sources=json.loads(Path('tray/sources.json').read_text())
    plugins={}
    for path,known in sources.items():
        rel=Path(path)
        plugin=rel.parts[0]
        src=root/plugin
        if not src.exists():
            src=Path('/usr/share/plasma/plasmoids')/plugin
        plugins[plugin]=src
        f=src/rel.relative_to(plugin)
        patch=Path('tray')/rel
        if not f.is_file() or (f.read_bytes()!=patch.read_bytes() and hashlib.sha256(f.read_bytes()).hexdigest() not in known):
            print('Preserving unmatched Plasma tray version:',f)
            return False
    for plugin,src in plugins.items():
        dest=root/plugin
        if dest.exists():
            shutil.copytree(dest,backup/'data/plasma/plasmoids'/plugin,symlinks=True)
        else:
            shutil.copytree(src,dest,symlinks=True)
        shutil.copytree(Path('tray')/plugin,dest,dirs_exist_ok=True)
        with (backup/'installed.txt').open('a') as log:print('plasma/plasmoids/'+plugin,file=log)
    return True

def configure_tray(config, backup, applying_layout=False):
    """Follow the top panel's wrapper to its tray, then find the battery by plugin."""
    import configparser, re, subprocess, os
    path=config/'plasma-org.kde.plasma.desktop-appletsrc'
    def read():
        ini=configparser.RawConfigParser(strict=False,delimiters=('=',))
        ini.optionxform=str
        ini.read(path)
        return ini
    def targets(ini):
        found=[]
        for section in ini.sections():
            m=re.fullmatch(r'Containments\]\[(\d+)\]\[Applets\]\[\d+',section)
            if not m or ini[section].get('plugin')!='org.kde.plasma.systemtray':continue
            ref=ini.get(section+'][Configuration','SystrayContainmentId',fallback='')
            tray='Containments]['+ref
            if ref.isdecimal() and ini.get(tray,'plugin',fallback='')=='org.kde.plasma.private.systemtray':
                found.append((ini.get('Containments]['+m[1],'location',fallback=''),tray))
        return [t for edge,t in found if edge=='3' or len(found)==1]
    if applying_layout:
        # Plasma creates containments asynchronously and writes appletsrc later.
        import time
        for attempt in range(60):
            current=read()
            if targets(current) and any(current[g].get("plugin")=="org.mooncat.spacer" for g in current.sections()):
                break
            time.sleep(0.2)
    if not applying_layout and not targets(read()):
        print('No unique panel tray yet. Apply Lunar Ink with Desktop Layout.')
        return
    if not shutil.which('kwriteconfig6'):
        raise SystemExit('Install kwriteconfig6 to configure the tray.')
    service='plasma-plasmashell.service'
    managed=False
    if shutil.which('systemctl') and os.getenv('DBUS_SESSION_BUS_ADDRESS'):
        pid=subprocess.run(['systemctl','--user','show','-p','MainPID','--value',service],
                           capture_output=True,text=True).stdout.strip()
        if pid.isdecimal() and int(pid)>1:
            env=Path('/proc',pid,'environ').read_bytes().split(b'\0')
            managed=('HOME='+str(Path.home())).encode() in env and ('DBUS_SESSION_BUS_ADDRESS='+os.environ['DBUS_SESSION_BUS_ADDRESS']).encode() in env
    def control(action):
        subprocess.run(['systemctl','--user',action,service],check=True)
    if managed:control('stop')
    try:
        ini=read()
        if not targets(ini):
            print('Plasma is still creating the layout. Sign out and back in to load the bundled tray settings.')
            return
        shutil.copy2(path,backup/'before-tray.ini')
        defaults=json.loads(Path('tray/defaults.json').read_text())
        def write(group,key,value):
            args=['kwriteconfig6','--file',str(path)]
            for item in group.split(']['):args+=['--group',item]
            subprocess.run(args+['--key',key,'true' if value is True else str(value)],check=True)
        for tray in targets(ini):
            for key,value in defaults.items():write(tray+'][General',key,value)
            for group in ini.sections():
                if group.startswith(tray+'][Applets][') and ini[group].get('plugin')=='org.kde.plasma.battery':
                    write(group+'][Configuration][General','showPercentage',True)
        print('Lunar Ink tray settings saved.')
    finally:
        if managed:control('start')
    if not managed:print('Sign out and back in to load the new tray if Plasma is running.')

if __name__=='__main__':
    import datetime,os
    if not os.getuid():raise SystemExit('Run as your desktop user.')
    os.chdir(Path(__file__).resolve().parent)
    home=Path.home()
    backup=home/'.local/state/lunar-ink'/datetime.datetime.now().strftime('tray-%Y%m%d-%H%M%S-%f')
    backup.mkdir(mode=0o700,parents=True)
    print('Backup:',backup)
    if not install_tray(Path(os.getenv('XDG_DATA_HOME',home/'.local/share')),backup):
        raise SystemExit('Unsupported tray version. No tray files changed.')
    configure_tray(Path(os.getenv('XDG_CONFIG_HOME',home/'.config')),backup)
