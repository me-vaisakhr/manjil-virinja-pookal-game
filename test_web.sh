#!/bin/sh
set -eu
cd "$(dirname "$0")"
for test_name in launch settings graphics touch slate vehicle-stream engine-init engine-real iphone-shell download-stall
do
    echo "-- $test_name"
    node "tests/$test_name.cjs"
done
node web/check-launch.cjs
node web/check-loader.cjs
TEST_UA=iPhone node web/check-loader.cjs
