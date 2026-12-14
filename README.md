# CVE-Pending — OpenAsar Unsigned Auto-Update RCE

**Target:** Discord Canary + OpenAsar bootstrap (nightly builds)  
**Version tested:** OpenAsar `nightly-5a44615`, Discord Canary `1.0.1424`  
**Severity:** Critical  
**Author:** @dopacodee  
**Status:** Unpatched — disclosed responsibly

---

## Vulnerability

OpenAsar's auto-update mechanism (`asarUpdate.js`) downloads a replacement `app.asar`
from GitHub Releases and writes it directly to disk with a single integrity check:

```js
if (!buf.toString('hex').startsWith('04000000')) return;
fs.writeFile(join(__filename, '..'), buf, ...);
```

The check validates only the 4-byte ASAR magic header (`04 00 00 00`), which is a
structural constant of the format and present in every valid ASAR file.

There is no:
- Cryptographic signature verification
- Hash pinning against a known-good value
- Certificate pinning on the HTTPS connection
- Integrity check on the resulting file after write

The update fires automatically ~3 seconds after Discord's main window loads.

---

## Impact

An attacker who can intercept or replace the update artifact gains arbitrary code
execution inside the Electron main process on the victim's machine. The payload runs
under the Discord process (signed binary), making detection by AV/EDR negligible.

**Attack vectors:**
- MitM via rogue CA installed in the Windows trust store
- Compromise of the GooseMod GitHub account or release pipeline
- DNS poisoning of `objects.githubusercontent.com`
- BGP hijack of GitHub's ASN

**Scale:** OpenAsar has ~2M active users. A single supply chain compromise delivers
RCE to all of them silently on next Discord launch.

---

## Proof of Concept

### Local test (no network required)

Demonstrates that Discord loads and executes any ASAR with valid magic bytes.

**Requirements:** Python 3, Node.js + npx

**1. Build the payload ASAR**
```
python build_payload.py
```

**2. Deploy and verify**
```
deploy.bat
```

If `%TEMP%\discord_pwn.txt` is created → confirmed.

**3. Restore**
```
restore.bat
```

---

### Network MitM test

Demonstrates the actual update vector.

**Requirements:** mitmproxy (`pip install mitmproxy`), payload.asar built

**1. Install mitmproxy CA into Windows trust store**
```
mitmdump --quiet
certutil -addstore root %USERPROFILE%\.mitmproxy\mitmproxy-ca-cert.cer
```

**2. Run the interceptor**
```
mitmdump -s mitm.py --listen-port 8080
```

**3. Launch Discord through the proxy**
```
set HTTPS_PROXY=http://127.0.0.1:8080
start %LOCALAPPDATA%\DiscordCanary\app-1.0.1424\DiscordCanary.exe
```

The interceptor replaces the GitHub release artifact in transit.
Discord writes the payload to disk and loads it on the next restart.

---

## Files

```
build_payload.py   builds payload.asar using @electron/asar
deploy.bat         backs up app.asar, deploys payload, verifies execution
restore.bat        restores original app.asar from backup
mitm.py            mitmproxy script for network-level interception
```

---

## Remediation

For the OpenAsar project:

1. Pin the expected SHA-256 of each release in a separate signed manifest
2. Verify the manifest signature with a hardcoded public key before writing
3. Alternatively, disable auto-update entirely and delegate to Discord's official updater

For users:

```json
// %APPDATA%\discordcanary\settings.json
{
  "openasar": {
    "autoupdate": false
  }
}
```

---

## Timeline

| Date | Event |
|------|-------|
| 2026-12-13 | Vulnerability discovered via static analysis |
| 2026-12-13 | PoC confirmed locally |
| TBD | Reported to OpenAsar maintainers |
| TBD | Public disclosure |

---

## References

- OpenAsar source: https://github.com/GooseMod/OpenAsar
- ASAR format spec: https://github.com/electron/asar
- Electron fuse documentation: https://www.electronjs.org/docs/latest/tutorial/fuses
