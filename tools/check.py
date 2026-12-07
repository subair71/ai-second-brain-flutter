"""Static contract checks. Flutter compilation and tests run separately."""
from pathlib import Path
import re, xml.etree.ElementTree as ET
root=Path(__file__).resolve().parents[1]
sources={p:p.read_text() for p in (root/'lib').rglob('*.dart')}
all_code='\n'.join(sources.values())
ui='\n'.join(v for p,v in sources.items() if 'presentation' in p.parts)
for term in ['set'+'State','Web'+'View','flutter_inapp'+'webview','Html'+'ElementView','dart:html']:
 assert term.lower() not in (all_code+(root/'pubspec.yaml').read_text()).lower(),term
assert not list((root/'assets').rglob('*.html'))
routes=set(map(int,re.findall(r'\b(\d+)=>',ui.split('Widget screen(int id,')[1].split('};')[0])))
assert routes==set(range(1,51)),routes
for p,s in sources.items():
 if p.parent.name=='domain':assert 'package:' not in s
 for rel in re.findall(r"(?:import|part) '([.\w/]+\.dart)'",s):assert (p.parent/rel).exists(),rel
for name in re.findall(r"(?:icon|circle|item|tile)\('([A-Z][A-Za-z0-9]*)'",ui):
 assert (root/'assets/icons'/f'{name}.svg').exists(),name
for svg in (root/'assets/icons').glob('*.svg'):ET.parse(svg)
for f in ['Regular.ttf','Semibold.ttf','orb.png']:assert (root/'assets'/f).stat().st_size>1024
print(f'{len(routes)} routes, {len(sources)} Dart files, {len(list((root/"assets/icons").glob("*.svg")))} vector assets. Native source checks passed.')
