def lock_count() -> int:
    return len(machine.execute("pgrep -f '[q]uickshell -p'")[1].split())


def unlock() -> None:
    machine.send_chars("foobar\n")
    wait_locked(False)
    machine.wait_until_fails("pgrep -f '[q]uickshell -p'", timeout=timedelta(seconds=15))


boot()

with subtest("a second qylock at the same time doesn't start"):
    machine.succeed(alice("qylock --theme sword >/tmp/a.log 2>&1 & qylock --theme sword >/tmp/b.log 2>&1 &"))
    wait_locked()
    machine.sleep(3)
    print(machine.succeed("cat /tmp/a.log /tmp/b.log"))
    assert lock_count() == 1
    unlock()

with subtest("when another locker takes over and unlocks, qylock exits"):
    start_lock("--theme sword")
    wait_locked()
    machine.sleep(3)
    machine.succeed(alice("hyprlock >/tmp/hyprlock.log 2>&1 &"))
    machine.sleep(5)
    machine.screenshot("hyprlock-took-over")
    machine.send_chars("foobar\n")
    wait_locked(False)
    machine.wait_until_fails("pgrep -f '[q]uickshell -p'", timeout=timedelta(seconds=15))
    machine.wait_until_fails("pgrep -x hyprlock", timeout=timedelta(seconds=15))
    machine.succeed("grep 'Another lock client unlocked the session' /tmp/qylock.log")

with subtest("locking works again afterwards"):
    start_lock("--theme sword")
    wait_locked()
    machine.sleep(3)
    unlock()

with subtest("a theme that doesn't exist exits 1 before locking"):
    status, out = machine.execute(alice("qylock --theme no-such-theme"))
    print(out)
    assert status == 1
    assert not hypr_locked()

with subtest("a theme that fails to load exits 1 and leaves the session locked"):
    machine.succeed("mkdir -p /tmp/themes/broken && echo 'Item {' >/tmp/themes/broken/Main.qml && chmod -R a+rX /tmp/themes")
    machine.succeed(alice("(QYLOCK_THEMES=/tmp/themes qylock --theme broken >/tmp/fail.log 2>&1; echo $? >/tmp/fail.status) &"))
    machine.wait_for_file("/tmp/fail.status")
    print(machine.succeed("cat /tmp/fail.log"))
    assert machine.succeed("cat /tmp/fail.status").strip() == "1"
    machine.sleep(2)
    assert hypr_locked()
    machine.screenshot("lock-failed")

with subtest("another lock takes over the session and unlocks it"):
    start_lock("--theme sword")
    machine.sleep(5)
    assert lock_running()
    machine.screenshot("taken-over")
    unlock()

with subtest("repeated lock and unlock leaves nothing behind"):
    for _ in range(3):
        start_lock("--theme sword")
        wait_locked()
        machine.sleep(3)
        unlock()
    assert lock_count() == 0
