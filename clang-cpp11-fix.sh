#!/bin/bash
# Fix MiniSat source for C++11 compatibility with modern Clang.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

# 1. Fix string literal / PRIx macro concatenation (need space between literal and macro)
#    e.g. "%"PRIu64  ->  "%" PRIu64
sed -i '' -E 's/"([^"]*)"(PRI[a-zA-Z0-9]+)/"\1" \2/g; s/(PRI[a-zA-Z0-9]+)"([^"]*)"/ \1 "\2"/g' \
    utils/Options.h core/Main.cc simp/Main.cc

# 2. Fix default argument in friend declaration of mkLit.
#    Move the default from the friend decl to the out-of-class definition.
sed -i '' 's/friend Lit mkLit(Var var, bool sign = false);/friend Lit mkLit(Var var, bool sign);/' \
    core/SolverTypes.h
sed -i '' 's/inline  Lit  mkLit     (Var var, bool sign)/inline  Lit  mkLit     (Var var, bool sign = false)/' \
    core/SolverTypes.h

# 3. Add missing memUsedPeak() for __APPLE__ in utils/System.cc.
#    Only patch if not already present after memUsed in the __APPLE__ block.
if ! grep -q 'Minisat::memUsedPeak' utils/System.cc; then
    sed -i '' '/return (double)t\.max_size_in_use \/ (1024\*1024); }/a\
double Minisat::memUsedPeak(void) { return memUsed(); }
' utils/System.cc
fi

echo "Done. MiniSat source patched for C++11/Clang compatibility."
