# No reader in the VM: qylock-fprint is written here instead, with modules
# that answer like pam_fprintd would (a match after a while, no match).
def fprint_service(auth: str) -> None:
    pam = machine.succeed("grep -o '/nix/store/[^ ]*/lib/security' /etc/pam.d/qylock | head -1").strip()
    machine.succeed(
        f"rm -f /etc/pam.d/qylock-fprint; printf '%s\\n' "
        f"'auth required {pam}/{auth}' 'account required {pam}/pam_permit.so' >/etc/pam.d/qylock-fprint"
    )


def lock(env: str = "QYLOCK_FINGERPRINT=1") -> None:
    machine.succeed(alice(f"{env} qylock --theme sword >/tmp/qylock.log 2>&1 &"))
    wait_locked()


def unlock_with_password() -> None:
    machine.send_chars("foobar\n")
    wait_locked(False)
    machine.wait_until_fails("pgrep -f '[q]uickshell -p'", timeout=timedelta(seconds=15))


boot()

with subtest("a matching finger unlocks"):
    fprint_service("pam_exec.so /run/current-system/sw/bin/sleep 20")
    lock()
    machine.sleep(3)
    assert hypr_locked()
    wait_locked(False)
    machine.wait_until_fails("pgrep -f '[q]uickshell -p'", timeout=timedelta(seconds=15))

with subtest("without QYLOCK_FINGERPRINT, no finger is asked for"):
    lock(env="")
    machine.sleep(25)
    assert hypr_locked()
    unlock_with_password()

with subtest("a finger that doesn't match leaves the password"):
    fprint_service("pam_deny.so")
    lock()
    machine.sleep(6)
    machine.screenshot("fingerprint-exhausted")
    assert hypr_locked()
    unlock_with_password()

with subtest("without the qylock-fprint service the password still works"):
    machine.succeed("rm /etc/pam.d/qylock-fprint")
    lock()
    machine.wait_until_succeeds("grep 'is the qylock-fprint PAM service installed' /tmp/qylock.log")
    machine.sleep(3)
    unlock_with_password()
