#!/usr/bin/env python3
"""Uso: shadowslice_merge.py <proyecto Gradle de Slice> <proyecto Gradle de Shadow Crystal>"""
import glob, os, re, shutil, subprocess, sys
S, H = sys.argv[1], sys.argv[2]
HERE = os.path.dirname(os.path.abspath(__file__))
main = os.path.join(H, 'app/src/main')

def copy(src, dst):
    if not os.path.exists(dst):
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy2(src, dst)

# 1. Java (la app y sus modulos deps)
for root in [f'{S}/app/src/main/java'] + glob.glob(f'{S}/deps/*/src/main/java'):
    for f in glob.glob(root + '/**/*.java', recursive=True):
        if f.endswith('DataFolderProvider.java'):
            continue  # usa recursos de la app suelta; no hace falta para jugar
        copy(f, os.path.join(main, 'java', os.path.relpath(f, root)))
copy(f'{HERE}/../java/ShadowSliceActivity.java', f'{main}/java/Hendrix/shadowslice/fnf/ShadowSliceActivity.java')

copy(f'{HERE}/../java/LaunchActivity.java', f'{main}/java/Hendrix/shadowslice/fnf/LaunchActivity.java')

# 1b. La actividad de Slice hereda de SU MainActivity (nunca de la de Shadow Crystal);
# si Slice no genero ninguna, hereda directo del GameActivity renombrado de Lime
PKG = 'Hendrix.shadowslice.fnf'
base = 'org.haxe.vslice.lime.GameActivity'
assert os.path.isfile(f'{main}/java/org/haxe/vslice/lime/GameActivity.java'), 'falta el GameActivity de Slice'
for f in glob.glob(f'{S}/**/MainActivity.java', recursive=True):
    code = open(f).read()
    found = re.search(r'^\s*package\s+([\w.]+)\s*;', code, re.M)
    if not found or 'org.haxe.vslice' not in code:
        continue
    pkg = found.group(1)
    dst = f'{main}/java/{pkg.replace(".", "/")}/MainActivity.java'
    copy(f, dst)
    if open(dst).read() == code:  # si difiere, es la de Shadow Crystal
        base = pkg + '.MainActivity'
        break
target = f'{main}/java/{PKG.replace(".", "/")}/ShadowSliceActivity.java'
code = open(target).read().replace('extends MainActivity', 'extends ' + base, 1)
open(target, 'w').write(code)
print('ShadowSliceActivity hereda de', base)

# 2. Librerias nativas, dentro de assets para no chocar
libs = {os.path.basename(f): f for f in glob.glob(f'{S}/**/arm64-v8a/*.so', recursive=True) if '/build/' not in f[len(S):]}
for need in ('liblime.so', 'libApplicationMain.so'):
    assert need in libs, f'falta {need}: {list(libs)}'
for name, f in libs.items():
    copy(f, f'{main}/assets/shadowslice_libs/arm64-v8a/{name}')

# 2b. Nombre interno (SONAME) igual al del archivo: asi el dlopen("liblime.so") que hace
# Haxe encuentra la libreria de Slice ya cargada y no la de Shadow Crystal
if not shutil.which('patchelf'):
    subprocess.run('sudo apt-get update && sudo apt-get install -y patchelf', shell=True, check=True)
for name in libs:
    so = f'{main}/assets/shadowslice_libs/arm64-v8a/{name}'
    old = subprocess.run(['patchelf', '--print-soname', so], capture_output=True, text=True, check=True).stdout.strip()
    print(f'SONAME {name}: antes="{old}"')
    if old != name:
        subprocess.run(['patchelf', '--set-soname', name, so], check=True)

# 3. Assets
src = f'{S}/app/src/main/assets'
assert os.path.isdir(src), 'Slice no trae assets'
shutil.copytree(src, f'{main}/assets/shadowslice', dirs_exist_ok=True)

# 4. Jars y dependencias de Gradle
for jar in glob.glob(f'{S}/**/libs/*.[ja]ar', recursive=True):
    if '/build/' not in jar[len(S):]:
        copy(jar, f'{H}/app/libs/{os.path.basename(jar)}')
gradle = open(f'{H}/app/build.gradle').read()
extra = []
for g in [f'{S}/app/build.gradle'] + glob.glob(f'{S}/deps/*/build.gradle'):
    for line in re.findall(r"^\s*implementation\s*\(?['\"][^'\"\n]+:[^'\"\n]+['\"]\)?", open(g).read(), re.M):
        coord = re.search(r"['\"]([^'\"]+)", line).group(1)
        if coord.rsplit(':', 1)[0] not in gradle and line.strip() not in extra:
            extra.append(line.strip())
if extra:
    gradle += '\ndependencies {\n\t' + '\n\t'.join(extra) + '\n}\n'
    open(f'{H}/app/build.gradle', 'w').write(gradle)

# 5. Manifest: la actividad en su propio proceso, y sus permisos
m = open(f'{main}/AndroidManifest.xml').read()
sm = open(f'{S}/app/src/main/AndroidManifest.xml').read()
for perm in re.findall(r'<uses-permission[^>]*/>', sm):
    name = re.search(r'android:name="([^"]+)"', perm).group(1)
    if name not in m:
        m = m.replace('<application', perm + '\n\t<application', 1)
activity = '''<activity android:name="Hendrix.shadowslice.fnf.ShadowSliceActivity" android:process=":shadowslice"
			android:label="Shadow Slice" android:exported="false" android:screenOrientation="sensorLandscape"
			android:resizeableActivity="false" android:launchMode="singleTop"
			android:configChanges="layoutDirection|locale|orientation|uiMode|screenLayout|screenSize|smallestScreenSize|keyboard|keyboardHidden|navigation" />
	</application>'''
if 'ShadowSliceActivity' not in m:
    m = m.replace('</application>', activity, 1)

# El icono abre LaunchActivity, que decide que motor arrancar
if 'LaunchActivity' not in m:
    block = r'<intent-filter[^>]*>(?:(?!</intent-filter>).)*?android\.intent\.category\.LAUNCHER(?:(?!</intent-filter>).)*?</intent-filter>'
    found = re.search(block, m, re.S)
    assert found, 'no se encontro el intent-filter LAUNCHER de Shadow Crystal'
    owner = m[m.rfind('<activity', 0, found.start()):found.start()]
    extra_attrs = ' '.join(re.findall(r'android:(?:label|icon|roundIcon|banner)="[^"]*"', owner.split('>')[0]))
    m = m[:found.start()] + m[found.end():]
    m = m.replace('</application>', f'''<activity android:name="Hendrix.shadowslice.fnf.LaunchActivity" android:exported="true"
			android:theme="@android:style/Theme.NoDisplay" {extra_attrs}>
			{found.group(0)}
		</activity>
	</application>''', 1)

open(f'{main}/AndroidManifest.xml', 'w').write(m)
# 6. compileSdk: el mayor de los dos proyectos
KEY = r'(ANDROID_BUILD_SDK_VERSION\s*=\s*)(\d+)'
hp, sp = f'{H}/gradle.properties', f'{S}/gradle.properties'
if os.path.exists(hp) and os.path.exists(sp):
    h, s2 = open(hp).read(), re.search(KEY, open(sp).read())
    if s2:
        h = re.sub(KEY, lambda x: x.group(1) + str(max(int(x.group(2)), int(s2.group(2)))), h)
        open(hp, 'w').write(h)

# 7. Memoria para Gradle y no recomprimir lo que ya viene comprimido
hp = f'{H}/gradle.properties'
props = open(hp).read() if os.path.exists(hp) else ''
props = re.sub(r'(?m)^org\.gradle\.jvmargs=.*\n?', '', props)
open(hp, 'w').write(props.rstrip('\n') + '\norg.gradle.jvmargs=-Xmx6g -XX:MaxMetaspaceSize=1g\n')
with open(f'{H}/app/build.gradle', 'a') as f:
    f.write("\nandroid {\n\tandroidResources {\n\t\tnoCompress 'ogg', 'mp3', 'mp4', 'mkv', 'astc', 'png'\n\t}\n}\n")

print('fusion lista; librerias:', sorted(libs), 'dependencias extra:', extra)
