# Compila y firma Jadetron.apk sin Gradle. Conservar clave\ para poder actualizar la app.
$ErrorActionPreference = 'Stop'
$p = $PSScriptRoot
$sdk = "$env:LOCALAPPDATA\Android\Sdk"
$bt = "$sdk\build-tools\36.0.0"
$jar = "$sdk\platforms\android-36\android.jar"
$jdk = "$env:LOCALAPPDATA\Android\jdk\bin"
function Test-Exit($paso) { if ($LASTEXITCODE -ne 0) { throw "Fallo: $paso" } }
$o = "$p\salida"
if (Test-Path $o) { Remove-Item $o -Recurse -Force }
New-Item -ItemType Directory -Force "$o\gen", "$o\clases", "$o\dex" | Out-Null
& "$bt\aapt2.exe" compile --dir "$p\res" -o "$o\res.zip"; Test-Exit 'recursos'
& "$bt\aapt2.exe" link -I $jar --manifest "$p\AndroidManifest.xml" -A "$p\assets" --java "$o\gen" -o "$o\base.apk" "$o\res.zip"; Test-Exit 'enlazar'
$src = @(Get-ChildItem "$p\src", "$o\gen" -Recurse -Filter *.java | ForEach-Object FullName)
& "$jdk\javac.exe" -nowarn -encoding UTF-8 -source 17 -target 17 -XDstringConcat=inline -classpath "$jar;$p\librerias\jsch.jar" -d "$o\clases" $src; Test-Exit 'javac'
& "$jdk\jar.exe" cf "$o\clases.jar" -C "$o\clases" .; Test-Exit 'jar'
& "$jdk\java.exe" -cp "$bt\lib\d8.jar" com.android.tools.r8.D8 --release --min-api 28 --lib $jar --output "$o\dex" "$o\clases.jar" "$p\librerias\jsch.jar"; Test-Exit 'd8'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$z = [IO.Compression.ZipFile]::Open("$o\base.apk", 'Update')
[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z, "$o\dex\classes.dex", 'classes.dex') | Out-Null
$z.Dispose()
& "$bt\zipalign.exe" -f 4 "$o\base.apk" "$o\alineado.apk"; Test-Exit 'zipalign'
$k = "$p\clave"
if (-not (Test-Path "$k\firma.jks")) {
    New-Item -ItemType Directory -Force $k | Out-Null
    [IO.File]::WriteAllText("$k\clave.txt", [guid]::NewGuid().ToString('N'))
    & "$jdk\keytool.exe" -genkeypair -keystore "$k\firma.jks" -storepass:file "$k\clave.txt" -alias app -keyalg RSA -keysize 3072 -validity 10000 -dname 'CN=Jadetron'; Test-Exit 'keytool'
}
& "$jdk\java.exe" -jar "$bt\lib\apksigner.jar" sign --ks "$k\firma.jks" --ks-pass "file:$k\clave.txt" --out "$p\Jadetron.apk" "$o\alineado.apk"; Test-Exit 'firmar'
"OK: $p\Jadetron.apk"