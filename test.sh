#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$ROOT"
DATA=$(mktemp -d)
trap 'rm -rf "$DATA"' EXIT
export XDG_DATA_HOME="$DATA"
# One import, two independent process restarts for persistence tests.
timeout "${IMPORT_TIMEOUT:-180}" godot --headless --path game --editor --import >/dev/null
run() { script=$1; shift; timeout "${TEST_TIMEOUT:-150}" godot --headless --path game --fixed-fps 60 --script "res://$script" "$@"; }
run save_test.gd -- write
run save_test.gd
run family_test.gd
run workshop_test.gd
run shift_test.gd
run order_test.gd
run nav_test.gd
run foundation_test.gd -- write
run foundation_test.gd
run practice_test.gd
run practice_test.gd -- read
run handling_test.gd
run handling_test.gd -- read
run traffic_test.gd
run saw_test.gd
run saw_test.gd -- read
run catalog_test.gd
run form_test.gd
run prep_test.gd
run production_test.gd
run career_test.gd
run career_nav_test.gd
run metal_test.gd
run probation_test.gd
run facility_test.gd
run art_test.gd
run shop_design_test.gd
run front_end_test.gd
run worker_realism_test.gd
run machine_visual_test.gd
run staff_life_test.gd
run finish_audio_test.gd
run management_test.gd
run economy_strategy_test.gd
run optimization_test.gd
run logistics_test.gd
run campaign_test.gd
run beta_journey_test.gd
run beta_balance_test.gd
run beta_ui_test.gd
run shift_review_test.gd
run guided_test.gd
run opening_test.gd
python clearance.py

