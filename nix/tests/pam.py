def failures() -> int:
    return int(machine.succeed("journalctl -b --no-pager | grep -c 'pam_unix(qylock:auth): authentication failure' || true").strip())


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

with subtest("a password typed while the last is still checked waits for it"):
    before = failures()
    # Themes clear the field on Enter.
    machine.send_chars("wrong\n")
    machine.send_chars("foobar\n")
    wait_locked(False)
    wait_lock_exited()
    # The first was checked, not cut short by the second.
    assert failures() == before + 1

with subtest("a prompt after the password gets an empty answer, and fails"):
    target = machine.succeed("readlink /etc/pam.d/qylock").strip()
    # pam_stress asks for a password of its own after pam_unix, and fails.
    pam = machine.succeed("grep -o '/nix/store/[^ ]*/lib/security' /etc/pam.d/qylock | head -1").strip()
    machine.succeed(
        f"rm /etc/pam.d/qylock; printf '%s\\n' "
        f"'auth required {pam}/pam_unix.so' 'auth required {pam}/pam_stress.so fail_1' >/etc/pam.d/qylock"
    )
    start_lock("--theme sword")
    wait_locked()
    machine.sleep(5)
    machine.send_chars("foobar\n")
    machine.wait_until_succeeds("grep 'PAM asked for more than the password' /tmp/qylock.log", timeout=timedelta(seconds=20))
    machine.sleep(3)
    assert hypr_locked()
    machine.succeed(f"rm /etc/pam.d/qylock; ln -s {target} /etc/pam.d/qylock")
    unlock_with_password()

with subtest("a lock that loses its PAM service exits 1, and leaves the session locked"):
    target = machine.succeed("readlink /etc/pam.d/qylock").strip()
    machine.succeed(alice("(qylock --theme sword >/tmp/qylock.log 2>&1; echo $? >/tmp/qylock.status) >/dev/null 2>&1 &"))
    wait_locked()
    machine.sleep(5)
    machine.succeed("rm /etc/pam.d/qylock")
    machine.send_chars("foobar\n")
    machine.wait_for_file("/tmp/qylock.status")
    print(machine.succeed("cat /tmp/qylock.log"))
    assert machine.succeed("cat /tmp/qylock.status").strip() == "1"
    machine.succeed("grep 'is the qylock PAM service installed' /tmp/qylock.log")
    machine.sleep(2)
    assert hypr_locked()
    # Another lock takes the session over.
    machine.succeed(f"ln -s {target} /etc/pam.d/qylock")
    start_lock("--theme sword")
    machine.sleep(5)
    assert lock_running()
    unlock_with_password()
