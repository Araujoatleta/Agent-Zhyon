"""Assemble the airplane-mode Linux desktop for the Hermes iPhone target.
No executable or image is fetched at runtime. Only named, hash-checked assets enter the app.
"""
import base64
import hashlib
import html as markup
import io
import subprocess
import tarfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
BUILD = HERE.parent / 'build'
CACHE = BUILD / 'linux-cache'
OUTPUT = BUILD / 'LinuxDesktop'
BIOS = 'https://raw.githubusercontent.com/copy/v86/3d290f2fcdde31e41a70374fc87fc6ba19bc6849/bios/'
ALPINE = 'https://dl-cdn.alpinelinux.org/alpine/v3.23/'
GUEST = {
    'musl': ('main/x86/musl-1.2.5-r24.apk', 'lib/ld-musl-i386.so.1',
             'cfc373b73542784561f4c16c08e711f720272b0e57325edeb12941b1e77058b4'),
    'ffi': ('main/x86/libffi-3.8.3-r0.apk', 'usr/lib/libffi.so.8.5.3',
            '1c7ca758996c0939d6b9762fdd5d6c7bdb6c1ea4b5643d0fe09b3a31473673f4'),
    'mpy': ('community/x86/micropython-1.26.1-r0.apk', 'usr/bin/micropython',
            'ced7c1ba1b0a6e309514e18acb8779d5322943512a9d0356e0600d41f4521f21'),
    'qjs': ('community/x86/quickjs-0.20250426-r0.apk', 'usr/bin/qjs',
            'f28b5336f14efdafe1c9f18bfbf0e678c361163dc08e3f3d0f7c284f360324ed'),
}
ASSETS = {
    **{name: (ALPINE + url, digest) for name, (url, _, digest) in GUEST.items()},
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
    # APK v2 concatenates multiple tar streams. Copy only the four pinned x86 files, never run installer scripts.
    for key, (_, path, _) in GUEST.items():
        with tarfile.open(fileobj=io.BytesIO(fetch(key)), mode='r:gz', ignore_zeros=True) as apk:
            images[key] = apk.extractfile(path).read()
    license_text = markup.escape(license_text + '\n' + (HERE / 'NOTICES.txt').read_text(encoding='utf-8'))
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
