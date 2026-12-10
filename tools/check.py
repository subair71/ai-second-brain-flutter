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
entry=(root/'lib/main.dart').read_text()
assert "presentation/gym_app.dart" in entry and 'GymApp()' in entry
product=(root/'lib/presentation/gym_app.dart').read_text()
assert "part 'club.dart'" in product and "home:const MemberStart()" in product
assert all(name not in product for name in ["part 'business.dart'", "part 'entry.dart'", "part 'memories.dart'"])
for p,s in sources.items():
 if p.parent.name=='domain':assert 'package:' not in s
 for rel in re.findall(r"(?:import|part) '([.\w/]+\.dart)'",s):assert (p.parent/rel).exists(),rel
for name in re.findall(r"(?:icon|circle|item|tile)\('([A-Z][A-Za-z0-9]*)'",ui):
 assert (root/'assets/icons'/f'{name}.svg').exists(),name
for svg in (root/'assets/icons').glob('*.svg'):ET.parse(svg)
for f in ['Regular.ttf','Semibold.ttf','orb.png']:assert (root/'assets'/f).stat().st_size>1024
print(f'Gym entry, {len(sources)} Dart files, {len(list((root/"assets/icons").glob("*.svg")))} vector assets. Native source checks passed.')
