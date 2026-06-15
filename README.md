# powershell-inline-python

OpenCode agent skill for running inline Python code on **Windows PowerShell**
without syntax errors from quoting conflicts.

## Install

```bash
npx skills add didyhu/powershell-inline-python -a opencode
```

Or from npm (after publishing):

```bash
npx skills add powershell-inline-python -a opencode
```

## Problem

`python -c "..."` in PowerShell breaks when the Python code contains `"`, `'`,
or `\` because PowerShell uses the same characters for its own quoting but with
different escaping rules (backtick `` ` `` vs Python's backslash `\`).

For example, this common pattern always fails:

```powershell
# BROKEN — \" is not an escape in PowerShell
python -c "import json; print(f'{s[\"key\"]}')"
```

## Solution

The skill teaches agents to use **PowerShell here-strings** (`@'...'@`), which
pass all content literally with zero escaping:

```powershell
python -c @'
import json
d = json.load(open("data.json"))
for s in d["schemes"]:
    if "gpu" in s["collide_backend"]:
        print(f"{s['scheme_id']:<30} {s['collide_backend']}")
'@
```

## Structure

```
skills/
└── powershell-inline-python/
    ├── SKILL.md
    └── scripts/
        └── Invoke-Python.ps1
```

## Helper function

```powershell
. <skill-path>\scripts\Invoke-Python.ps1

# Pipe a script (supports here-strings naturally)
@'
import sys
print(f"Hello {sys.argv[1]}")
'@ | Invoke-Python -ArgumentList "world"

# Short inline
Invoke-Python -Script "print(2+2)"
```
