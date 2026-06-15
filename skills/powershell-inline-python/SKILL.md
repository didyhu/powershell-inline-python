---
name: powershell-inline-python
description: >
  How to run inline Python code (`python -c "...")` on **Windows PowerShell**
  without syntax errors caused by quoting conflicts. Use this skill whenever
  the agent needs to execute a Python one-liner or short script via `-c` on
  Windows and sees quotation marks inside the code. Also use proactively when
  the agent is about to write a `python -c` command in PowerShell — check if
  the code contains `'`, `"`, or `\` that would clash with PowerShell's quoting.
  IMPORTANT: Only relevant on Windows (PowerShell). On macOS/Linux with bash/zsh
  the standard quoting rules apply.
---

# PowerShell Inline Python

When running Python inline code via `python -c "..."` in PowerShell,
quoting conflicts are inevitable. PowerShell uses `"` and `'` for strings
and `` ` `` (backtick) for escaping. Python uses the same quotes but
`\` for escaping. Nesting them in one command line leads to syntax errors.

## ⚠️ Anti‑patterns — These WILL cause syntax errors

| Pattern | Error |
|---------|-------|
| `python -c "print(f'{s[\"key\"]}')"` | `SyntaxError: '[' was never closed` — `\"` is NOT an escaped quote in PowerShell, the `"` after `\` closes the PowerShell string |
| `python -c "print(f'{s[`"key`"]}')"` | Works for quoting but `\U` in paths like `C:\Users\...` triggers Python `unicodeescape` errors |
| `python --% -c "import json; print(1)"` | `--%` passes `"` literally to Python, causing `unterminated string literal` |

## ✅ Correct approach — Here-string `@'...'@`

PowerShell's **single-quoted here-string** (`@'...'@`) treats all content as
literal characters. No escaping needed for `"`, `'`, `\`, `$`, or any other
character. This is the only approach that guarantees zero quoting conflicts.

```powershell
python -c @'
# Your Python code here — all quotes are literal
import json
d = json.load(open("data.json"))
for s in d["schemes"]:
    if "gpu" in s["collide_backend"]:
        print(f"{s['scheme_id']:<30} collide={s['collide_backend']}")
'@
```

**Important:** `@'...'@` must have the closing `'@` on its own line at the
start of the line (no leading whitespace). The Python code can contain any
characters freely.

### Limitations & workarounds

| Situation | Workaround |
|-----------|-----------|
| Need PowerShell variables in the code | Use `@"..."@` (double-quoted here-string) and escape `$` with `` `$ `` |
| Very long scripts (>20 lines) | Use the `Invoke-Python` helper (see Pattern 2) which writes a temp file |
| Need to capture output for further use | Use `$result = python -c @'...'@` |

### Pattern 1 — Inline here-string (recommended for short code)

```powershell
python -c @'
import json
d = json.load(open("data.json"))
[print(f"{s['id']:<20} {s['name']}") for s in d if s["active"]]
'@
```

### Pattern 2 — Use the bundled helper function (recommended for longer scripts)

```powershell
# Locate and dot-source the helper
$helper = Get-ChildItem -Recurse -Filter "Invoke-Python.ps1" `
  -Path "$env:USERPROFILE\.config\opencode\skills", "$env:USERPROFILE\.agents\skills", ".agents\skills" `
  -ErrorAction SilentlyContinue | Select-Object -First 1
if ($helper) { . $helper.FullName } else { throw "Invoke-Python.ps1 not found" }

# Pipe a script to Invoke-Python (uses temp file internally)
@'
import json, sys
d = json.load(open(sys.argv[1]))
for s in d:
    if s["score"] > 0.8:
        print(s["name"])
'@ | Invoke-Python -ArgumentList "data.json"

# Or pass script as a parameter
Invoke-Python -Script "print('hello from python')"
```

### Pattern 3 — Manual temp file (fallback)

```powershell
@'
import json
d = json.load(open("data.json"))
print(d["version"])
'@ | Out-File -FilePath "$env:TEMP\_py.py" -Encoding utf8
python "$env:TEMP\_py.py"
```

## 📖 How this skill works (important for the agent to understand)

The root cause is that **PowerShell and Python share the same quote characters
but have different escaping rules**. The here-string `@'...'@` bypasses ALL
PowerShell parsing — the content is passed as-is to Python, so Python sees
exactly what you wrote with no transformations.

### How the agent should handle inline Python

1. **Always use `@'...'@`** for `python -c` on Windows PowerShell
2. **Never use `\"`** — it doesn't work in PowerShell
3. **For scripts with file paths**, either:
   - Use forward slashes in paths (Python accepts them on Windows)
   - Use raw strings: `r"C:\path\to\file"`
   - Pipe through `Invoke-Python` which handles encoding and cleanup
4. **When output needs to be captured**, assign the result:
   ```powershell
   $result = python -c @'
   print("hello")
   '@
   ```
