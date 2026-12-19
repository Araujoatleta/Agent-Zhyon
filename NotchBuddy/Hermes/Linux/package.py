"""Assemble the airplane-mode Linux desktop for the Hermes iPhone target.
No executable or image is fetched at runtime. Only named, hash-checked assets enter the app.
"""
import base64
import hashlib
import io
import subprocess
import tarfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
BUILD = HERE.parent / 'build'
CACHE = BUILD / 'linux-cache'
OUTPUT = BUILD / 'LinuxDesktop'
BIOS = 'https://raw.githubusercontent.com/copy/v86/3d290f2fcdde31e41a70374fc87fc6ba19bc6849/bios/'
ASSETS = {
    'v86.tgz': ('https://registry.npmjs.org/v86/-/v86-0.5.494.tgz',
                'dca62ce13eed80cb3733251103c3770d3ef6e778bdff73cde429b885efef95d4'),
    'linux': ('https://i.copy.sh/buildroot-bzimage68.bin',
              '507a759c70ab7a490a233be454d0b5b88bc667956a410b531cb4edc091e2eb1c'),
    'bios': (BIOS + 'seabios.bin', '73e3f359102e3a9982c35fce98eb7cd08f18303ac7f1ba6ebfbe6cdc1c244d98'),
    'vga': (BIOS + 'vgabios.bin', 'a4bc0d80cc3ca028c73dafa8fee396b8d054ce87ebd8abfbd31b06b437607880'),
}


def fetch(name):
    url, digest = ASSETS[name]
    dest = CACHE / name
    if dest.is_file() and hashlib.sha256(dest.read_bytes()).hexdigest() == digest:
        return dest.read_bytes()
    print('Linux:', name, flush=True)
    data = subprocess.check_output(['curl', '-fsSL', '--proto', '=https', '--retry', '3',
                                    '--max-time', '120', '--max-filesize', '20000000', url])
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError('Linux: unexpected SHA-256 for ' + name)
    dest.write_bytes(data)
    return data


def build():
    CACHE.mkdir(exist_ok=True, parents=True)
    OUTPUT.mkdir(exist_ok=True, parents=True)
    with tarfile.open(fileobj=io.BytesIO(fetch('v86.tgz')), mode='r:gz') as pkg:
        def member(name):
            return pkg.extractfile('package/' + name).read()
        engine = member('build/libv86.js').decode()
        images = {'wasm': member('build/v86.wasm'), 'fallback': member('build/v86-fallback.wasm')}
        license_text = member('LICENSE').decode()
    for key in ('linux', 'bios', 'vga'):
        images[key] = fetch(key)
    html = (HERE / 'desktop.html').read_text(encoding='utf-8')
    for key, data in images.items():
        html = html.replace('@@' + key + '@@', base64.b64encode(data).decode('ascii'))
    for key, data in [('engine', engine), ('css', '\n'.join((HERE / f).read_text(encoding='utf-8')
                                                           for f in ('desktop.css', 'genesis.css'))),
                      ('desktop', (HERE / 'desktop.js').read_text(encoding='utf-8').replace(
                          '/* task module */', (HERE / 'tasks.js').read_text(encoding='utf-8')).replace(
                          '/* genesis module */', (HERE / 'genesis.js').read_text(encoding='utf-8'))),
                      ('license', license_text)]:
        html = html.replace('@@' + key + '@@', data.replace('</script', r'<\/script'))
    (OUTPUT / 'desktop.html').write_text(html, encoding='utf-8')
    print('Linux desktop:', OUTPUT / 'desktop.html')


if __name__ == '__main__':
    build()
