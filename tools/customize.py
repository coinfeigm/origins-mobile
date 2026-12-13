"""Apply Origins-specific Android packaging to a verified upstream checkout."""
from pathlib import Path
import re, shutil, sys, xml.etree.ElementTree as ET
here=Path(__file__).resolve().parents[1]
engine=Path(sys.argv[1]).resolve()
app=engine/'android/app'
main=app/'src/main'
digest=(here/'pack.sha256').read_text().strip()
assert re.fullmatch('[a-f0-9]{64}',digest)
def update(file,original,replacement):
    text=file.read_text()
    assert text.count(original)==1,(file,original)
    file.write_text(text.replace(original,replacement))

gradle=app/'build.gradle'
update(gradle,"applicationId 'com.wowee.client'","applicationId 'asia.originswow.mobile'")
update(gradle,'versionCode gitVersionCode',"versionCode (100000 + (System.getenv('GITHUB_RUN_NUMBER') ?: '1').toInteger())")
update(gradle,'versionName gitVersion',"versionName '0.1.0-beta'")
update(gradle,'    into stagedAssets',"""    into stagedAssets
    from("${repoRoot}/OriginsHUD") {
        into 'Data/expansions/wotlk/interface/addons/ArcTouch'
    }
    from("${repoRoot}/LICENSE") { into 'assets/licenses/WoWee' }""")
shutil.copytree(here/'ArcTouch',engine/'OriginsHUD',dirs_exist_ok=True)
for file in (here/'android').glob('*.java'):
    (main/'java/com/wowee/client'/file.name).write_text(file.read_text().replace('PACK_SHA256',digest))
update(main/'res/values/strings.xml','>WoWee<','>Origins Mobile<')
manifest=main/'AndroidManifest.xml'
update(manifest,'android:name="com.wowee.client.WoweeActivity"', '''android:name="com.wowee.client.WoweeActivity"
            android:exported="false"
            android:screenOrientation="sensorLandscape"
            android:configChanges="keyboard|keyboardHidden|orientation|screenSize|screenLayout|smallestScreenSize|uiMode" />
        <activity
            android:name="com.wowee.client.OriginsActivity"''')
ET.parse(manifest)
auth=engine/'src/ui/auth_screen.cpp'
update(auth,'"ChromieCraft", "logon.chromiecraft.com"','"Origins WoW", "play.originswow.asia"')
update(auth,'if (hostname_.empty()) hostname_.setText("localhost");','hostname_.setText("play.originswow.asia"); setPort(3724);')
update(auth,'authHandler.connect(hostname_.text(), static_cast<uint16_t>(port))','authHandler.connect("play.originswow.asia", 3724)')
s=auth.read_text()
start=s.index('    // ---- which server')
end=s.index('        PaperUI::FieldOpts opts;\n        opts.placeholder = "account name";',start)
s=s[:start]+'''    ui_.text(col.at(), "Origins WoW    /    play.originswow.asia", labelSize, theme.inkSoft);
    col.gap(labelRow + px(kRowGap));
    {
'''+s[end:]
start=s.index('    // ---- the disclosure')
end=s.index('    // ---- server, expansion, assets',start)
s=s[:start]+'''    advancedOpen_ = false;
'''+s[end:]
auth.write_text(s)

# Shared CI IP addresses can hit Maven Central's request limit. Use Google's
# Maven Central mirror for plugins and libraries, retaining upstream fallback.
settings=engine/'android/settings.gradle'
text=settings.read_text()
assert text.count('mavenCentral()') == 2
settings.write_text(text.replace('mavenCentral()', "maven { url = uri('https://maven-central.storage-download.googleapis.com/maven2/') }; mavenCentral()"))
