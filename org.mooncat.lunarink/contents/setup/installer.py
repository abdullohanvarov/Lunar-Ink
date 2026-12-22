"""Lunar Ink terminal installer for Plasma 6."""
import argparse, datetime, os, platform, shutil, subprocess, sys, tempfile
from pathlib import Path
parser=argparse.ArgumentParser(description="Install Lunar Ink by mooncat for this account. Default installs components and styles the system tray.")
parser.add_argument('action',nargs='?',choices=['install','check','apply','layout'],default='install',
                    help='apply changes appearance only. layout also replaces widgets and panels.')
args=parser.parse_args()
if not os.getuid(): sys.exit('Run as your desktop user without sudo.')
home=Path.home()
data=Path(os.getenv('XDG_DATA_HOME',home/'.local/share'))
config=Path(os.getenv('XDG_CONFIG_HOME',home/'.config'))
theme='org.mooncat.lunarink'
if not shutil.which('plasmashell') or ' 6.' not in subprocess.getoutput('plasmashell --version'):
    sys.exit('Plasma 6 required.')
if args.action in ['layout','apply'] and not shutil.which('plasma-apply-lookandfeel'):
    sys.exit('Install plasma-apply-lookandfeel first.')
print('Lunar Ink 1.0.2 • mooncat •',data,flush=True)
for app in ['gtk-launch','spectacle','firefox','systemd-run','flock']:
    if not shutil.which(app):print('Missing optional screen tool:',app)
if subprocess.call(['/usr/bin/python3','-I','-c','import dbus, requests']):
    print('Chat and Translator require python3-dbus and python3-requests.')
if args.action=='check':sys.exit()
if args.action=='layout' and input('Replace desktop widgets and panels? Type LAYOUT to continue: ')!='LAYOUT':
    sys.exit('Cancelled.')
stamp=datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f')
backup=home/'.local/state/lunar-ink'/stamp
backup.mkdir(mode=0o700,parents=True)
print('Backup:',backup,flush=True)
for key in ['kdeglobals','plasmarc','plasmashellrc','plasma-org.kde.plasma.desktop-appletsrc','kwinrc','kcminputrc','ksplashrc','kdedefaults','kglobalshortcutsrc']:
    src=config/key
    if src.exists():
        dest=backup/'config'/key
        dest.parent.mkdir(exist_ok=True)
        (shutil.copytree if src.is_dir() else shutil.copy2)(src,dest)
data.mkdir(exist_ok=True,parents=True)
with tempfile.TemporaryDirectory(dir=data) as tmp:
    stage=Path(tmp)
    shutil.copytree('data',stage,dirs_exist_ok=True,symlinks=True)
    for meta in (stage/"plasma/plasmoids").glob("*/metadata.json.in"):
        meta.rename(meta.with_name("metadata.json"))
    (stage/"org.mooncat.lunarink/translate/launch").chmod(0o755)
    for f in (stage/'applications').glob('*.desktop'):
        f.write_text(f.read_text().replace('@DATA@',str(data)))
    for group in ['icons','color-schemes','applications','plasma/plasmoids','.']:
        files=[stage/'org.mooncat.lunarink'] if group=='.' else list((stage/group).iterdir())
        for src in files:
            rel=src.relative_to(stage)
            dst=data/rel
            dst.parent.mkdir(parents=True,exist_ok=True)
            if dst.exists() or dst.is_symlink():
                if not ('mooncat' in src.name or 'LunarInk' in src.name or src.name=='lunarink-grid.svg'):
                    print('Keeping existing',rel)
                    continue
                old=backup/'data'/rel
                old.parent.mkdir(parents=True,exist_ok=True)
                shutil.move(dst,old)
            src.rename(dst)
            with (backup/'installed.txt').open('a') as log:print(rel,file=log)
# Copy the theme when running from the extracted source tree.
source=Path(__file__).resolve().parents[2]
target=data/'plasma/look-and-feel'/theme
if target.resolve()!=source:
    target.parent.mkdir(parents=True,exist_ok=True)
    if target.exists():
        old=backup/'data/plasma/look-and-feel'/theme
        old.parent.mkdir(parents=True,exist_ok=True)
        shutil.move(target,old)
    shutil.copytree(source,target,ignore=shutil.ignore_patterns('__pycache__'))
defaults=target/'contents/defaults'
defaults.write_text(defaults.read_text().replace('ColorScheme=BreezeDark','ColorScheme=LunarInk'))
import runpy
tray=runpy.run_path("tray_support.py")
compatible=tray["install_tray"](data,backup)
if shutil.which('kbuildsycoca6'):subprocess.run(['kbuildsycoca6'],check=True)
if args.action in ['layout','apply']:
    subprocess.run(['plasma-apply-lookandfeel','-a',theme]+(['--resetLayout'] if args.action=='layout' else []),check=True)
if compatible:
    tray['configure_tray'](config,backup,applying_layout=args.action=='layout')
else:
    print('Tray unchanged because the installed Plasma applets differ from the tested versions.')
print('Installed. System Settings → Colors & Themes → Global Theme → Lunar Ink. Select Desktop Layout to recreate the panels.')
