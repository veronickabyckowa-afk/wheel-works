for name in "save_test.gd -- write" save_test.gd shift_test.gd order_test.gd nav_test.gd; do
timeout 15 godot --headless --path game --fixed-fps 60 --script res://$name
done
