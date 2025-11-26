#!/bin/bash
# Usage: ./check_16kb_support.sh <path_to_search>

SEARCH_DIR="${1:-.}"
echo "Searching for .so files in $SEARCH_DIR..."

find "$SEARCH_DIR" -name "*.so" -print0 | while IFS= read -r -d '' lib; do
    # Check for LOAD segments with alignment less than 2**14 (16KB)
    # We look for 'align 2**12' (4KB) which is the common failure case.
    # We want 'align 2**14' or higher.
    
    # Using objdump to get headers
    HEADERS=$(objdump -p "$lib" 2>/dev/null)
    
    if [ -z "$HEADERS" ]; then
        echo "⚠️  COULD NOT READ: $lib (objdump failed)"
        continue
    fi

    if echo "$HEADERS" | grep -q "align 2\*\*12"; then
        echo "❌ INCOMPATIBLE (4KB aligned): $lib"
    elif echo "$HEADERS" | grep -q "align 2\*\*13"; then
        echo "❌ INCOMPATIBLE (8KB aligned): $lib"
    else
        # Verify it has 16KB+ alignment
        if echo "$HEADERS" | grep -q "align 2\*\*1[4-9]"; then
             echo "✅ COMPATIBLE (16KB+ aligned): $lib"
        else
             # If we don't see explicit 16KB+ alignment but also no 4KB/8KB, it might be weird or have no LOAD segments?
             # Let's print the LOAD lines for manual inspection if needed.
             echo "⚠️  UNKNOWN/OTHER: $lib"
             echo "$HEADERS" | grep LOAD | head -n 2
        fi
    fi
done
