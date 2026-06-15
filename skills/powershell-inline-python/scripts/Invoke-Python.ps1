function Invoke-Python {
  <#
    .SYNOPSIS
      Execute Python code safely from PowerShell (no quoting conflicts).
    .DESCRIPTION
      Writes the Python script to a temporary file and executes it, avoiding
      all quoting conflicts between PowerShell and Python inline -c code.
      The temp file is automatically deleted after execution.
    .PARAMETER Script
      The Python code to execute. Can be passed as a parameter or piped in.
    .PARAMETER ArgumentList
      Arguments to pass to the Python script (becomes sys.argv[1:]).
    .PARAMETER PassThru
      Return the script output as a single string (instead of lines).
    .PARAMETER NoCleanup
      Keep the temp file after execution (for debugging).
    .EXAMPLE
      # Basic usage
      @'
      import json
      d = json.load(open("data.json"))
      print(d["version"])
      '@ | Invoke-Python

      # With arguments
      Invoke-Python -Script "import sys; print(sys.argv[1])" -ArgumentList "hello"

      # Capture output
      $result = Invoke-Python -Script "print(2+2)"
  #>
  param(
    [Parameter(Mandatory, ValueFromPipeline)]
    [string]$Script,
    [string[]]$ArgumentList,
    [switch]$PassThru,
    [switch]$NoCleanup
  )

  $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
  $tempFile = "$env:TEMP\py-inline-$timestamp.py"

  try {
    Out-File -FilePath $tempFile -InputObject $Script -Encoding utf8 -Force
    $output = & python.exe $tempFile @ArgumentList 2>&1

    if ($LASTEXITCODE -ne 0) {
      Write-Output "Python exited with code $LASTEXITCODE"
    }

    if ($PassThru) {
      Write-Output ($output -join "`n")
    } else {
      Write-Output $output
    }
  } finally {
    if (-not $NoCleanup -and (Test-Path $tempFile)) {
      Remove-Item -LiteralPath $tempFile -Force -ErrorAction SilentlyContinue
    }
  }
}
