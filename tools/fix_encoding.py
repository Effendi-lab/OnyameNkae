"""Fix UTF-8 corruption caused by encoding round-trip issues.
Reads file as raw bytes, re-interprets using common wrong encodings."""

import os
import sys

def try_fix(filepath):
    with open(filepath, 'rb') as f:
        raw = f.read()
    
    # Try decoding as cp1252 (Windows Western) then re-encoding as UTF-8
    try:
        decoded = raw.decode('cp1252')
        reencoded = decoded.encode('utf-8')
        # Check if the result looks correct (should have valid UTF-8 sequences)
        try:
            reencoded.decode('utf-8')
            # Check if common Dangme characters are present
            text = reencoded.decode('utf-8')
            if 'ɔ' in text or 'Bahá' in text:
                return reencoded
        except:
            pass
    except:
        pass
    
    # Try decoding as latin-1 then re-encoding as UTF-8
    try:
        decoded = raw.decode('latin-1')
        reencoded = decoded.encode('utf-8')
        try:
            text = reencoded.decode('utf-8')
            if 'ɔ' in text or 'Bahá' in text:
                return reencoded
        except:
            pass
    except:
        pass
    
    return None

base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
files = ['krobo_hidden_words_arabic.json', 'krobo_persian_hidden_words.json']

for fname in files:
    filepath = os.path.join(base_dir, 'assets', 'data', fname)
    fixed = try_fix(filepath)
    if fixed:
        # Verify it's valid UTF-8 by decoding
        fixed.decode('utf-8')
        with open(filepath, 'wb') as f:
            f.write(fixed)
        print(f"Fixed: {fname}")
    else:
        print(f"Could not fix: {fname}")
