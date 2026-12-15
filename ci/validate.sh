#!/bin/sh
# Static checks before building: the site's own content check (advancednetman/automation/validate.py: section links,
# local assets, one h1, résumé is a PDF) and shell syntax. Uses the local python3 if present, otherwise a python
# container (the CI builders have only Docker).
set -eu
if command -v python3 >/dev/null 2>&1; then python3 advancednetman/automation/validate.py
else docker run --rm -e PYTHONDONTWRITEBYTECODE=1 -v "$PWD:/w:ro" -w /w python:3.13-alpine python3 advancednetman/automation/validate.py; fi
for f in ci/*.sh advancednetman/automation/*.sh; do sh -n "$f"; done
echo 'validate: ok'
