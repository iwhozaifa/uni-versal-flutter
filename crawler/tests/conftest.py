import sys
from pathlib import Path

# Make the crawler modules importable as top-level modules (as main.py does).
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
