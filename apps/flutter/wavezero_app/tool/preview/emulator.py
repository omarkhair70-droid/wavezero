"""Isolated CI emulator, synthetic audio only. No real phone, user account or mic."""
import hashlib, io, json, math, os, pathlib, re, struct, subprocess, time, wave, zipfile, zlib
import xml.etree.ElementTree as ET
P = pathlib.Path
APP = 'com.omarkhair.wavezero.preview198x'
assert os.environ.get('GITHUB_ACTIONS') == 'true'
OUT = P('screens')
OUT.mkdir(exist_ok=True)
def adb(*args):
    return subprocess.check_output(['adb','-e',*args],timeout=45)
def shell(*args):
    return adb('shell',*args).decode('utf-8','replace').strip()
assert shell('getprop','ro.kernel.qemu') == '1' or shell('getprop','ro.boot.qemu') == '1'
assert not shell('pm','path',APP)
apk='build/app/outputs/flutter-apk/app-debug.apk'
bt=next(p for p in sorted((P(os.environ['ANDROID_HOME'])/'build-tools').iterdir(),reverse=True) if (p/'aapt').is_file())
pkg=subprocess.check_output([bt/'aapt','dump','badging',apk]).decode()
assert "package: name='"+APP+"'" in pkg and "'x86_64'" in pkg
print('Verified isolated debug identity',APP,hashlib.sha256(P(apk).read_bytes()).hexdigest(),flush=True)
print(adb('install',apk))
assert shell('pm','path',APP)
def snap(name):
    time.sleep(.6)
    data=adb('exec-out','screencap','-p')
    assert data.startswith(b'\x89PNG')
    (OUT/(name+'.png')).write_bytes(data)
    print('screen',name,len(data),flush=True)
def tone(freq,secs):
    stream=io.BytesIO()
    with wave.open(stream,'wb') as wav:
        wav.setparams((1,2,48000,0,'NONE',''))
        frames=b''.join(struct.pack('<h',int(2200*math.sin(math.tau*freq*i/48000))) for i in range(48000))
        wav.writeframes(frames*secs)
    return stream.getvalue()
def chunk(key,v):return struct.pack('>I',len(v))+key+v+struct.pack('>I',zlib.crc32(key+v))
png=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',64,64,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(b''.join(b'\0'+b''.join(bytes((155,64,44) if (x-32)**2+(y-32)**2<380 else (36,46,39)) for x in range(64)) for y in range(64))))+chunk(b'IEND',b'')
audio=tone(220,35)
def desc(name,mime,data):
    return dict(name=name,media_type=mime,byte_count=len(data),sha256=hashlib.sha256(data).hexdigest())
manifest=dict(schema='wavezero.session/1',session_id='d75a8b77-51cc-4590-ac25-eb36b22f4a2e',created_at=time.strftime('%Y-%m-%dT%H:%M:%SZ',time.gmtime()),kind='BENCH_TEST',title='Bench 220',source=dict(desc('source.wav','audio/wav',audio),channels=1,sample_rate=48000,frames=len(audio[44:])//2),cover=desc('cover.png','image/png',png))
with zipfile.ZipFile('Bench.wzsession','w',zipfile.ZIP_DEFLATED) as z:
    z.writestr('manifest.json',json.dumps(manifest))
    z.writestr('source.wav',audio)
    z.writestr('cover.png',png)
P('Voice.wav').write_bytes(tone(330,4))
for f in ('Bench.wzsession','Voice.wav'):
    adb('push',f,'/sdcard/Download/'+f)
    shell('am','broadcast','-a','android.intent.action.MEDIA_SCANNER_SCAN_FILE','-d','file:///sdcard/Download/'+f)
width,height=map(int,re.findall(r'(\d+)x(\d+)',shell('wm','size'))[-1])
def nodes():
    xml=adb('exec-out','uiautomator','dump','/dev/tty')
    if b'</hierarchy>' not in xml:return []
    root=ET.fromstring(xml.split(b'</hierarchy>')[0]+b'</hierarchy>')
    return [(' '.join([n.get('text',''),n.get('content-desc','')]).strip(),list(map(int,re.findall(r'\d+',n.get('bounds',''))))) for n in root.iter('node')]
def find(label,tap=True,scroll=False,optional=False):
    rows=[]
    for i in range(6):
        time.sleep(.65)
        rows=nodes()
        for s,b in rows:
            if label.lower() in s.lower() and len(b)==4:
                if tap:shell('input','tap',str((b[0]+b[2])//2),str((b[1]+b[3])//2))
                print('matched',label,flush=True)
                return True
        if scroll and i>=1:shell('input','swipe',str(width//2),str(3*height//4),str(width//2),str(height//3),'360')
    if optional:return False
    snap('unresolved')
    raise AssertionError((label,rows[:40]))
def pick(label):
    if not find(label,optional=True):
        find('Show roots')
        find('Downloads')
        find(label)
def playing():
    state=shell('dumpsys','media_session')
    assert APP in state and re.search(r'state=(PLAYING|3)',state),state[:2400]
    print('MediaSession PLAYING',flush=True)
shell('input','keyevent','KEYCODE_HOME')
time.sleep(1)
shell('input','swipe',str(width//2),str(9*height//10),str(width//2),str(height//6),'400')
snap('01-launcher')
shell('am','start','-n',APP+'/com.omarkhair.wavezero.MainActivity')
snap('02-launch-sample')
time.sleep(4)
snap('03-field')
find('WaveZero Studio',scroll=True)
snap('04-shelf')
find('Choose a session')
pick('Bench.wzsession')
find('I have permission',scroll=True)
snap('05-review')
find('Keep original',scroll=True)
find('Play original',tap=False)
snap('06-desk')
find('Play original')
find('Now Playing',tap=False)
snap('07-player')
playing()
shell('input','keyevent','KEYCODE_BACK')
find('WaveZero Studio',scroll=True)
find('Bench 220')
find('Import a WAV take',scroll=True)
pick('Voice.wav')
find('Edit take',scroll=True)
snap('08-editor')
find('Save arrangement',scroll=True)
find('Render a WAV',scroll=True)
find('Play mix',tap=False,scroll=True)
snap('09-master')
find('Play mix',scroll=True)
find('Now Playing',tap=False)
snap('10-playback')
playing()
assert 'android.permission.RECORD_AUDIO: granted=true' not in shell('dumpsys','package',APP)
print('PASS generated session -> player -> take -> render -> player. Microphone remained ungranted.')
