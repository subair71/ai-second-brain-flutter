"""Generate platform scaffolding once, leaving the application source untouched."""
import pathlib,subprocess,shutil,tempfile,plistlib
root=pathlib.Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as tmp:
 p=pathlib.Path(tmp)/'second_brain'
 subprocess.run(['flutter','create','--no-pub','--org','com.bilvok','--platforms=android,ios',str(p)],check=True)
 for name in ['android','ios']:
  if not (root/name).exists():shutil.copytree(p/name,root/name)
def replace(p,old,new):
 if old not in p.read_text():raise RuntimeError('Check generated template: '+str(p))
 p.write_text(p.read_text().replace(old,new))
main=root/'android/app/src/main'
manifest=main/'AndroidManifest.xml'
if 'android.permission.RECORD_AUDIO' not in manifest.read_text():
 replace(manifest,'<application','''<uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <uses-permission android:name="android.permission.USE_BIOMETRIC"/>
    <queries><intent><action android:name="android.intent.action.TTS_SERVICE"/></intent></queries>
    <application android:allowBackup="false"''')
 manifest.write_text(manifest.read_text().replace('android:label="second_brain"','android:label="Bilvok Gym"'))
if 'android:host="login-callback"' not in manifest.read_text():
 replace(manifest,'</activity>','''<intent-filter>
          <action android:name="android.intent.action.VIEW"/>
          <category android:name="android.intent.category.DEFAULT"/>
          <category android:name="android.intent.category.BROWSABLE"/>
          <data android:scheme="com.bilvok.gym" android:host="login-callback"/>
        </intent-filter></activity>''')
activity=next(main.rglob('MainActivity.kt'))
activity.write_text(activity.read_text().replace('FlutterActivity','FlutterFragmentActivity'))
for style in (main/'res').rglob('styles.xml'):
 import re
 style.write_text(re.sub(r'parent="@android:style/Theme\.[^"]+"','parent="Theme.AppCompat.DayNight.NoActionBar"',style.read_text()))
gradle=root/'android/app/build.gradle.kts'
if gradle.exists() and 'androidx.appcompat:appcompat' not in gradle.read_text():
 gradle.write_text(gradle.read_text().replace('minSdk = flutter.minSdkVersion','minSdk = maxOf(24, flutter.minSdkVersion)')+'\ndependencies { implementation("androidx.appcompat:appcompat:1.7.0") }\n')
info=root/'ios/Runner/Info.plist'
data=plistlib.loads(info.read_bytes())
data.update(CFBundleDisplayName='Bilvok Gym',NSMicrophoneUsageDescription='Speak with your gym assistant.',NSFaceIDUsageDescription='Unlock your gym workspace.',NSPhotoLibraryUsageDescription='Select a gym member photo.')
data['NSCameraUsageDescription']='Scan a member pass at your gym entrance.'
data['CFBundleURLTypes']=[{'CFBundleURLSchemes':['com.bilvok.gym']}]
info.write_bytes(plistlib.dumps(data))
if 'ScheduledNotificationReceiver' not in manifest.read_text():
 replace(manifest,'<application','<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>\n    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>\n    <application')
 replace(manifest,'</application>',"""<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
          <intent-filter>
            <action android:name="android.intent.action.BOOT_COMPLETED"/>
            <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
          </intent-filter>
        </receiver>
    </application>""")
if gradle.exists() and 'desugar_jdk_libs' not in gradle.read_text():
 replace(gradle,'compileOptions {','compileOptions {\n        isCoreLibraryDesugaringEnabled = true')
 with gradle.open('a') as f:f.write('\ndependencies { coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5") }\n')
delegate=root/'ios/Runner/AppDelegate.swift'
if delegate.exists() and 'UNUserNotificationCenter.current().delegate' not in delegate.read_text():
 s=delegate.read_text().replace('import UIKit','import UIKit\nimport UserNotifications')
 if 'return super.application(' in s:
  s=s.replace('return super.application(', 'UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate\n    return super.application(',1)
 delegate.write_text(s)
subprocess.run(['flutter','pub','get'],cwd=root,check=True)


# CI debug signing keys rotate. Keep the original workspace installed alongside the demo.
if 'applicationIdSuffix = ".gym"' not in gradle.read_text():
 replace(gradle,'defaultConfig {','defaultConfig {\n        applicationIdSuffix = ".gym"')

# The pinned SQLite plugin's API 32 target predates Flutter's AndroidX dependencies.
# Only change the project-local copy. Leave the shared pub cache untouched.
import json,re,urllib.parse
cfg=root/'.dart_tool/package_config.json'
pkg=next(x for x in json.loads(cfg.read_text())['packages'] if x['name']=='sqlite3_flutter_libs')
src=pathlib.Path(urllib.parse.unquote(urllib.parse.urlparse(urllib.parse.urljoin(cfg.as_uri(),pkg['rootUri'])).path))
local=root/'.dart_tool/gym_sqlite_plugin'
if src.resolve()!=local.resolve():
 shutil.copytree(src,local,dirs_exist_ok=True)
script=local/'android/build.gradle'
updated,num=re.subn(r'(compileSdk(?:Version)?\s*(?:=\s*)?)32\b',r'\g<1>36',script.read_text())
if not num and not re.search(r'compileSdk(?:Version)?\s*(?:=\s*)?36\b',updated):
 raise RuntimeError('Review SQLite Android compile SDK')
script.write_text(updated)
override=root/'pubspec_overrides.yaml'
if not override.exists():
 override.write_text('dependency_overrides:\n  sqlite3_flutter_libs:\n    path: .dart_tool/gym_sqlite_plugin\n')
subprocess.run(['flutter','pub','get'],cwd=root,check=True)

from mobile_health import configure
configure(root)

# Each gym can be installed alongside other tenants with its own store identity.
import os
from xml.sax.saxutils import escape
label = os.environ.get('GYM_APP_LABEL', 'Ultimate Fitness')
bundle = os.environ.get('GYM_APP_ID')
scheme = os.environ.get('GYM_AUTH_SCHEME', 'com.bilvok.gym')
if bundle and not re.fullmatch(r'[a-z][a-z0-9]*(?:\.[a-z][a-z0-9]*)+', bundle):
 raise ValueError('Use a reverse-domain GYM_APP_ID.')
if not re.fullmatch(r'[a-z][a-z0-9.-]*', scheme):
 raise ValueError('Use a valid GYM_AUTH_SCHEME.')
xml = re.sub(r'android:label="[^"]*"', lambda _: 'android:label="' + escape(label, {'"':'&quot;'}) + '"', manifest.read_text(), count=1)
xml = re.sub(r'android:scheme="[^"]+" android:host="login-callback"', lambda _: 'android:scheme="' + scheme + '" android:host="login-callback"', xml)
manifest.write_text(xml)
ios_info = plistlib.loads(info.read_bytes())
ios_info.update(CFBundleDisplayName=label, CFBundleURLTypes=[{'CFBundleURLSchemes':[scheme]}])
info.write_bytes(plistlib.dumps(ios_info))
if bundle:
 kotlin = re.sub(r'applicationId = "[^"]+"', 'applicationId = "' + bundle + '"', gradle.read_text())
 gradle.write_text(kotlin.replace('applicationIdSuffix = ".gym"', '// Tenant-specific application ID'))
 proj = root/'ios/Runner.xcodeproj/project.pbxproj'
 proj.write_text(re.sub(r'PRODUCT_BUNDLE_IDENTIFIER = [^;]+;', lambda m: 'PRODUCT_BUNDLE_IDENTIFIER = '+bundle+('.RunnerTests' if '.RunnerTests' in m[0] else '')+';', proj.read_text()))
subprocess.run(['dart', 'run', 'tools/brand_icons.dart', os.environ.get('GYM_APP_ICON', 'tools/brand/ultimate-fitness.png')], cwd=root, check=True)
