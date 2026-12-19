#!/bin/bash
# Runs InimWhisper from source on a Mac (double-click in Finder, or run in Terminal).
cd "$(dirname "$0")"
if [ ! -d .venv ]; then
  echo "Ilk calistirma: kurulum yapiliyor, bir dakika surebilir..."
  echo "First run: setting things up, this takes a minute..."
  python3 -m venv .venv || { echo "Python 3 gerekli / Python 3 is needed: https://www.python.org/downloads/"; exit 1; }
  .venv/bin/python -m pip install -q -r ../requirements-mac.txt
fi
exec .venv/bin/python inimwhisper.py "$@"
