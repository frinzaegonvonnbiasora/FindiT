# Development Environment Troubleshooting Guide

This guide provides an end-to-end audit, resolution path, and compatibility plan for running Node.js, npm, and the Firebase CLI on Windows 11 with PowerShell.

---

## 1. Environment Audit Results

| Parameter | Detected Value | Status & Context |
| :--- | :--- | :--- |
| **Node.js Runtime** | `v26.13.1` | **Bleeding-edge / Future release**. Higher than upstream engine requirements (`superstatic`), triggering `EBADENGINE` warnings. |
| **Package Manager** | `npm 11.20.0` | **Modern npm 11**. Enforces strict lifecycle script controls via `allowScripts`. |
| **Global npm Path** | `C:\Users\frinz\AppData\Roaming\npm` | Standard Windows Roaming user profile path where global CLI executables and shims reside. |
| **Installed Target Tool** | `firebase-tools 15.37.0` | **Installed successfully**. Node package located at `...\AppData\Roaming\npm\node_modules\firebase-tools`. |
| **Shell & Execution Policy** | Windows PowerShell 5.1 (`Restricted` default) | Windows blocks `.ps1` scripts by default (`UnauthorizedAccess`). Resolved via in-memory `-Scope Process Bypass`. |

---

## 2. Re-Running the Install & Resolving Warnings

### Warning Classification: Safe to Ignore vs. Action Required

```mermaid
flowchart TD
    A["Install Warnings Detected"] --> B["Safe to Ignore"]
    A --> C["Action Required / Configurable"]
    
    B --> B1["<b>npm warn deprecated</b><br/>glob, uuid, json-ptr, node-domexception<br/><i>(Harmless upstream sub-dependencies)</i>"]
    B --> B2["<b>npm warn EBADENGINE</b><br/>superstatic@10.0.0 requires 20 || 22 || 24<br/><i>(Does not affect login or FlutterFire CLI)</i>"]

    C --> C1["<b>npm.ps1 Execution Policy Error</b><br/>Blocked by PowerShell Restricted policy<br/><i>(Use npm.cmd or Set-ExecutionPolicy)</i>"]
    C --> C2["<b>npm warn install-scripts</b><br/>protobufjs & re2 scripts blocked<br/><i>(Whitelist via --allow-scripts)</i>"]
```

#### Safe to Ignore
- **`npm warn deprecated (glob, uuid, json-ptr, node-domexception)`**: Upstream sub-dependencies bundled within `firebase-tools`. Completely safe to ignore; these do not affect CLI functionality.
- **`npm warn EBADENGINE (superstatic@10.0.0)`**: `superstatic` powers local static hosting previews. It issues a non-blocking warning when executed on Node versions above 24. It does not interfere with `firebase login` or `flutterfire configure`.

#### Action Required / Configurable
- **`npm.ps1 UnauthorizedAccess`**: Caused by PowerShell's default script execution policy. Solved by calling `npm.cmd` or bypassing the policy.
- **`npm warn install-scripts (protobufjs, re2)`**: In npm 11+, lifecycle install scripts are silenced by default unless explicitly allowed.

---

### Exact PowerShell Commands to Re-Run Install

Run either of the following commands in your PowerShell terminal:

#### Approach A: One-Time Whitelist Flag (Recommended)
```powershell
npm.cmd install -g firebase-tools --allow-scripts=protobufjs,re2
```

#### Approach B: Persistent npm Config Whitelist
```powershell
npm.cmd config set allow-scripts=protobufjs,re2 --location=user
npm.cmd install -g firebase-tools
```

---

### What to Expect if a Native Module Lacks a Prebuilt Binary

- **`protobufjs`**: Runs a pure JavaScript post-install compilation script for Protocol Buffer runtime stubs. Finishes within seconds.
- **`re2`**: Attempts to download a pre-compiled native C++ binary matching your Node ABI.
  - Because Node `v26` is a future/bleeding-edge release, official pre-compiled binaries for `re2` may not yet be published.
  - If a prebuilt binary is missing and Visual Studio C++ Build Tools (`node-gyp`) are absent, `re2` emits a build warning and **gracefully falls back to JavaScript's native RegExp engine**.
  - `firebase-tools` operates normally with zero crashes.

---

## 3. Verification

### Verification Commands

Execute in your PowerShell prompt:

```powershell
# Standard invocation
firebase --version
```

```powershell
# Windows CMD fallback (if PowerShell execution policy intercepts firebase.ps1)
firebase.cmd --version
```

```powershell
# Direct NPX fallback
npx firebase-tools --version
```

### Expected Output
```text
15.37.0
```

---

### Quick Fix for Cache / Permission Locks (`EPERM` on `configstore`)

If you encounter an error like:
```text
Error: EPERM: operation not permitted, open 'C:\Users\frinz\.config\configstore\firebase-tools.json'
```
Firebase stores preference and update-check data in your user profile under `.config\configstore`. If a stale process or sandbox creates an exclusive lock on that JSON file, delete the cached folder to reset it immediately:

```powershell
Remove-Item -Recurse -Force "$env:USERPROFILE\.config\configstore"
```

---

## 4. Version & Compatibility Guidance

### Short Answer
- **For Right Now (`firebase login` & `flutterfire configure`)**: **No need to switch.** Node `v26.13.1` is completely capable of authenticating with Google and generating `firebase_options.dart`.
- **For Full Features & Deployment (Cloud Functions, Emulators, Hosting)**: **Yes, switch to Node 22 LTS.**

---

### Why Switching to Node 22 LTS Matters

1. **Google Cloud Functions Support**: Firebase Cloud Functions runtimes officially support **Node 18, 20, and 22**. Node 26 code is rejected upon deployment to Cloud Functions.
2. **Local Firebase Emulators**: The Firestore rule emulator and `superstatic` web server are verified against LTS engines; running them on Node 26 can lead to unexpected socket or engine crashes.
3. **Prebuilt Native Addons**: C++ native modules (such as `re2` and `grpc`) provide stable prebuilt binaries for Node 22, eliminating all `node-gyp` compilation warnings on Windows.

---

### Step-by-Step Clean Switch Using `nvm-windows`

To manage and switch Node versions without breaking other tools:

```powershell
# 1. Download and install nvm-windows
# Download nvm-setup.exe from: https://github.com/coreybutler/nvm-windows/releases

# 2. Open a new PowerShell terminal and install Node 22 LTS
nvm install 22

# 3. Switch active runtime to Node 22
nvm use 22

# 4. Verify your active environment
node -v   # Expected: v22.x.x
npm -v    # Expected: 10.x.x or bundled LTS npm

# 5. Reinstall firebase-tools under the Node 22 LTS environment
npm install -g firebase-tools
```
