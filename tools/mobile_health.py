"""Wire platform permissions, the permission explanation and release signing."""
from pathlib import Path
import plistlib
import re


def configure(root: Path) -> None:
    main = root / "android/app/src/main"
    manifest = main / "AndroidManifest.xml"
    xml = manifest.read_text()
    if "android.permission.health.READ_STEPS" not in xml:
        xml = xml.replace("<application", '<uses-permission android:name="android.permission.health.READ_STEPS"/>\n    <application', 1)
        xml = xml.replace("<queries>", '<queries><package android:name="com.google.android.apps.healthdata"/>', 1)
        xml = xml.replace("</application>", """
        <activity android:name=".StepPrivacyActivity" android:exported="true">
          <intent-filter>
            <action android:name="androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE"/>
          </intent-filter>
        </activity>
        <activity-alias android:name=".ViewPermissionUsageActivity" android:exported="true"
          android:targetActivity=".StepPrivacyActivity" android:permission="android.permission.START_VIEW_PERMISSION_USAGE">
          <intent-filter>
            <action android:name="android.intent.action.VIEW_PERMISSION_USAGE"/>
            <category android:name="android.intent.category.HEALTH_PERMISSIONS"/>
          </intent-filter>
        </activity-alias>
    </application>""", 1)
        manifest.write_text(xml)
    activity = next(main.rglob("MainActivity.kt"))
    namespace = activity.read_text().splitlines()[0]
    activity.with_name("StepPrivacyActivity.kt").write_text(namespace + """

import android.app.Activity
import android.os.Bundle
import android.widget.TextView

class StepPrivacyActivity : Activity() {
    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        setContentView(TextView(this).apply {
            setPadding(48, 80, 48, 48)
            textSize = 18f
            text = "Step data and privacy\\n\\nImporting steps reads the current gym day's total only when you tap Import my steps. In sample mode the total stays on this device. In a connected gym it is stored with your member profile. You can revoke read access in Health Connect at any time."
        })
    }
}
""")
    gradle = root / "android/app/build.gradle.kts"
    kotlin = gradle.read_text().replace("maxOf(24,", "maxOf(26,")
    if "GYM_UPLOAD_KEYSTORE" not in kotlin:
        kotlin = kotlin.replace("    buildTypes {", """
    val uploadStore = System.getenv("GYM_UPLOAD_KEYSTORE")
    if (!uploadStore.isNullOrBlank()) {
        signingConfigs.create("gymUpload") {
            storeFile = file(uploadStore)
            storePassword = System.getenv("GYM_UPLOAD_STORE_PASSWORD")
            keyAlias = System.getenv("GYM_UPLOAD_ALIAS")
            keyPassword = System.getenv("GYM_UPLOAD_KEY_PASSWORD")
        }
    }
    gradle.taskGraph.whenReady {
        if (allTasks.any { it.project.path == ":app" && it.name in setOf("assembleRelease", "bundleRelease", "packageRelease", "signReleaseBundle") }) {
            require(!uploadStore.isNullOrBlank()) { "Configure the gym upload keystore before building a release." }
        }
    }
    buildTypes {""")
        kotlin = kotlin.replace('signingConfig = signingConfigs.getByName("debug")', 'signingConfig = signingConfigs.findByName("gymUpload")')
    gradle.write_text(kotlin)
    info = root / "ios/Runner/Info.plist"
    settings = plistlib.loads(info.read_bytes())
    settings["NSHealthShareUsageDescription"] = "Import your daily step total into your gym member profile."
    info.write_bytes(plistlib.dumps(settings))
    entitlements = root / "ios/Runner/Runner.entitlements"
    values = plistlib.loads(entitlements.read_bytes()) if entitlements.exists() else {}
    values["com.apple.developer.healthkit"] = True
    entitlements.write_bytes(plistlib.dumps(values))
    project = root / "ios/Runner.xcodeproj/project.pbxproj"
    pbx = project.read_text()
    if "CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;" not in pbx:
        pbx = re.sub(r"(\s+)(PRODUCT_BUNDLE_IDENTIFIER = [^;\n]+;)", lambda m: m[0] if "RunnerTests" in m[2] else m[1] + "CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;" + m[1] + m[2], pbx)
    project.write_text(pbx.replace("IPHONEOS_DEPLOYMENT_TARGET = 13.0;", "IPHONEOS_DEPLOYMENT_TARGET = 14.0;"))
