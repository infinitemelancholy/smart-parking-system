#!/usr/bin/env pwsh
# Regenerates docs/report.pdf from docs/report.typ.
#
# Requirements: Typst 0.11 or newer (https://typst.app).
# The three UML PNGs (uml_domain.png, uml_interfaces.png, uml_service.png)
# must sit next to report.typ; they are committed, so no Python is needed to
# rebuild the PDF.
#
# Usage:  ./build-report.ps1

$ErrorActionPreference = "Stop"
$docs = Join-Path $PSScriptRoot "docs"

if (-not (Get-Command typst -ErrorAction SilentlyContinue)) {
    Write-Error "typst was not found on PATH. Install it from https://typst.app and retry."
}

Push-Location $docs
try {
    typst compile report.typ report.pdf
    Write-Host "Wrote $docs\report.pdf"
}
finally {
    Pop-Location
}
