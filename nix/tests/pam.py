def failures() -> int:
    return int(machine.succeed("journalctl -b --no-pager | grep -c 'pam_unix(qylock:auth): authentication failure' || true").strip())


def unlock() -> None:
    machine.send_chars("foobar\n")
    wait_locked(False)
    machine.wait_until_fails("pgrep -f '[q]uickshell -p'", timeout=timedelta(seconds=15))


boot()

with subtest("passwords are checked by the qylock PAM service"):
    start_lock("--theme sword")
    wait_locked()
    machine.sleep(5)
    machine.send_chars("wrong\n")
    machine.wait_until_succeeds("journalctl -b --no-pager | grep 'pam_unix(qylock:auth): authentication failure'")
    machine.sleep(3)

with subtest("an empty Enter doesn't start PAM"):
    before = failures()
    machine.send_key("ret")
    machine.sleep(4)
    assert failures() == before
    assert hypr_locked()

with subtest("a password typed while the last is still checked replaces it"):
    machine.send_chars("wrong\n")
    # Themes keep the text after Enter: select it, so typing replaces it.
    machine.send_key("ctrl-a")
    machine.send_chars("foobar\n")
    wait_locked(False)
    machine.wait_until_fails("pgrep -f '[q]uickshell -p'", timeout=timedelta(seconds=15))

with subtest("without its PAM service it fails, and stays locked"):
    target = machine.succeed("readlink /etc/pam.d/qylock").strip()
    machine.succeed("rm /etc/pam.d/qylock")
    start_lock("--theme sword")
    wait_locked()
    machine.sleep(5)
    machine.send_chars("foobar\n")
    machine.wait_until_succeeds("grep 'is the qylock PAM service installed' /tmp/qylock.log")
    machine.sleep(2)
    assert hypr_locked()
    machine.succeed(f"ln -s {target} /etc/pam.d/qylock")
    machine.sleep(2)
    unlock()
