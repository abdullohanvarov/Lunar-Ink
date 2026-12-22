import fcntl
import os
from pathlib import Path
import subprocess
import tempfile
def notice(text):
    import dbus
    bus=dbus.SessionBus()
    service=bus.get_object('org.freedesktop.Notifications','/org/freedesktop/Notifications')
    dbus.Interface(service,'org.freedesktop.Notifications').Notify(
        'Search Screen',0,'edit-find','Search Screen',text,[],{},6000)

import base64, secrets, subprocess, time
from http.server import BaseHTTPRequestHandler, HTTPServer

def submit(image):
    key='/'+secrets.token_urlsafe(32)
    page=b'''<!doctype html><meta charset="utf-8"><title>Search Screen</title>
    <style>body{background:#1e1e2e;color:#cba6f7;font:18px system-ui;display:grid;place-items:center;height:90vh}</style>
    <form method="post" enctype="multipart/form-data" action="https://lens.google.com/v3/upload">
    Searching Google Lens...<input hidden type=file name="encoded_image"></form>
    <script>
    const bytes=Uint8Array.from(atob("''' + base64.b64encode(image) + b'''"),c=>c.charCodeAt(0));
    const items=new DataTransfer();
    items.items.add(new File([bytes],"selection.png",{type:"image/png"}));
    document.querySelector("input").files=items.files;
    document.forms[0].submit();
    </script>'''
    class Handler(BaseHTTPRequestHandler):
        def log_message(self,*args): pass
        def do_GET(self):
            if self.path!=key or self.headers.get('Host')!=host:
                self.send_error(404);return
            self.send_response(200)
            self.send_header('Content-Type','text/html; charset=utf-8')
            self.send_header('Content-Length',str(len(page)))
            self.send_header('Cache-Control','no-store')
            self.send_header('Referrer-Policy','no-referrer')
            self.send_header('Content-Security-Policy',"default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; frame-ancestors 'none'; form-action https://lens.google.com https://www.google.com")
            self.end_headers()
            self.wfile.write(page)
            self.server.sent=True
    with HTTPServer(('127.0.0.1',0),Handler) as server:
        host='127.0.0.1:'+str(server.server_port)
        server.timeout=.25
        server.sent=False
        subprocess.run(['/usr/bin/systemd-run','--user','--quiet','--collect','/usr/bin/firefox','--new-tab','http://'+host+key],check=True)
        deadline=time.monotonic()+18
        while not server.sent and time.monotonic()<deadline: server.handle_request()
        return server.sent

def main():
    os.umask(0o077)
    runtime=Path(os.environ['XDG_RUNTIME_DIR'])
    with (runtime/'dusklens.lock').open('w') as lock:
        try: fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
        except BlockingIOError:
            notice("A search is already in progress.")
            return
        with tempfile.TemporaryDirectory(dir=runtime,prefix='dusklens-') as folder:
            path=Path(folder)/'selection.png'
            result=subprocess.run(['/usr/bin/spectacle','-i','-b','-n','-r','-o',str(path)])
            if not path.is_file():
                print("Selection cancelled or unavailable", result.returncode, flush=True)
                return
            image=path.read_bytes()
        if not image.startswith(b'\x89PNG\r\n\x1a\n'):
            notice('The selected area was not a PNG. Please select again.')
            return
        try:
            if submit(image):
                print('Firefox received selection',flush=True)
                return
        except (OSError,subprocess.SubprocessError):
            pass
        notice('Firefox could not open the image. Try launching Firefox first.')

if __name__=='__main__': main()
