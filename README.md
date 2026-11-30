# ALGO/LAPCP

Developer: Ahmed AZIBI
Education: ENSH - BLIDA - Algiers
Email: Ahmed.Azibi@ensh.dz

Two apps from one code base: English (for everyone) and Arabic (with the scientific words in English).

## Content
Sources live in `content/` (base_en.json, ar_overrides.json, toolkit.json).
`python tools/build_content.py` creates assets/courses_*.json and the PDFs.

## APKs
Push to GitHub, open Actions, run "Build APKs". Two artifacts: ALGO-LAPCP-en-apk and ALGO-LAPCP-ar-apk.
