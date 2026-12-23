boot()
assert not hypr_locked()

start_lock("--theme pixel-dusk-city")
wait_locked()
machine.sleep(5)  # the theme fades in
machine.screenshot("locked")

with subtest("a wrong password keeps it locked"):
    machine.send_chars("wrong\n")
    machine.sleep(5)
    assert hypr_locked()
    assert lock_running()
    machine.screenshot("wrong-password")

with subtest("the right password unlocks"):
    machine.send_chars("foobar\n")
    wait_locked(False)
    machine.wait_until_fails("pgrep -f '[q]uickshell -p'", timeout=timedelta(seconds=15))
    machine.screenshot("unlocked")

