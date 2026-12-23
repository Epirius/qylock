def lock_and_wait(args: str, env: str = "") -> None:
    machine.succeed(alice(f"{env} qylock {args} >/tmp/qylock.log 2>&1 &"))
    wait_locked()
    machine.sleep(3)


def theme_used(log: str = "/tmp/qylock.log") -> str:
    return machine.succeed(f"sed -n 's/^qylock: theme //p' {log}").strip()


boot()

# The launcher, not the themes, is under test (unlock.py tries every theme):
# a pool of two is enough to see the random pick.
themes = ["pixel-dusk-city", "sword"]
machine.succeed(
    "mkdir /tmp/pool && cd /tmp/pool && "
    + " ".join(f"ln -s $(dirname $(readlink -f $(command -v qylock)))/../share/qylock/themes/{t} {t};" for t in themes)
)

with subtest("without --theme it picks a theme at random, never the same twice in a row"):
    used = []
    for i in range(3):
        lock_and_wait("", env="QYLOCK_THEMES=/tmp/pool")
        used.append(theme_used())
        print(machine.succeed("cat /tmp/qylock.log"))
        machine.screenshot(f"random-{i}")
        unlock_with_password()
    print(used)
    assert all(t in themes for t in used)
    assert used[0] != used[1] and used[1] != used[2]  # so both were picked

with subtest("bad arguments exit 2 without locking"):
    assert machine.execute(alice("qylock --theme"))[0] == 2
    assert machine.execute(alice("qylock --nope"))[0] == 2
    assert machine.execute(alice("qylock --grace soon"))[0] == 2
    assert not hypr_locked()

with subtest("--preview shows the theme in a window without locking"):
    machine.succeed(alice("qylock --preview --theme sword >/tmp/preview.log 2>&1 &"))
    machine.wait_until_succeeds(alice("hyprctl --instance 0 clients | grep 'qylock: sword'"), timeout=timedelta(seconds=30))
    machine.sleep(5)
    assert not hypr_locked()
    machine.screenshot("preview")
    machine.send_chars("foobar\n")
    wait_lock_exited()
    assert not hypr_locked()

with subtest("--grace: a key unlocks without a password until it ends"):
    lock_and_wait("--theme sword --grace 60")
    machine.send_chars("x")
    wait_locked(False)
    wait_lock_exited()

    lock_and_wait("--theme sword --grace 1")
    # Typed into the password field: a wrong password.
    machine.send_chars("x\n")
    machine.sleep(3)
    assert hypr_locked()
    machine.screenshot("after-grace")
    unlock_with_password()

with subtest("the launcher holds the single-instance lock, quickshell doesn't"):
    lock_and_wait("--theme sword")
    # An fd quickshell had would go to its children (PAM's), which can
    # outlive it and keep the lock taken.
    pid = machine.succeed("pgrep -f '[q]uickshell -p'").strip()
    fds = machine.succeed(f"ls -l /proc/{pid}/fd")
    print(fds)
    assert "qylock.lock" not in fds
    status, out = machine.execute(alice("qylock --theme sword"))
    print(out)
    assert status == 0 and "another qylock is running" in out
    assert machine.succeed("pgrep -f '[q]uickshell -p'").split() == [pid]
    unlock_with_password()

with subtest("without the qylock PAM service it exits 1 without locking"):
    machine.succeed("mv /etc/pam.d/qylock /etc/pam.d/qylock.away")
    status, out = machine.execute(alice("qylock --theme sword 2>&1"))
    machine.succeed("mv /etc/pam.d/qylock.away /etc/pam.d/qylock")
    print(out)
    assert status == 1 and "PAM" in out
    assert not hypr_locked()
    assert not lock_running()

with subtest("QYLOCK_THEMES can be a relative path"):
    # Not backgrounded as a whole: a subshell would keep the output open.
    machine.succeed(alice("cd /tmp; QYLOCK_THEMES=pool qylock >/tmp/qylock.log 2>&1 &"))
    wait_locked()
    machine.sleep(3)
    assert theme_used() in themes
    unlock_with_password()
