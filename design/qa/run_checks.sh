export PATH="/c/src/flutter/bin:$PATH"; cd /c/Users/Mahdi/Downloads/FE-design/fighter_edge
mkdir -p $TEMP/fe  # whole-app checks: bash design/qa/run_checks.sh (about 8 minutes)
echo "commit $(git rev-parse --short HEAD) $(date +%H:%M)"
dart format --output=none --set-exit-if-changed . | tail -1; echo "format exit ${PIPESTATUS[0]}"
flutter analyze 2>&1 | tail -2
flutter test --exclude-tags golden --reporter compact 2>&1 | tr '\r' '\n' > $TEMP/fe/t.log; grep -E "\[E\]" $TEMP/fe/t.log | sort -u | head -30; tail -1 $TEMP/fe/t.log
flutter test --tags golden --reporter compact 2>&1 | tr '\r' '\n' | tail -1
flutter test test/design/matrix_test.dart --dart-define=DESIGN_MATRIX=true --dart-define=REPORT=$(cygpath -m $TEMP)/fe/matrix.md --reporter compact 2>&1 | tr "\r" "\n" | tail -1; sed -n 3,20p $TEMP/fe/matrix.md
git checkout -- windows
