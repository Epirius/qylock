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
    unlock_with_password()
    machine.screenshot("unlocked")


with subtest("every theme takes a wrong password, then the right one"):
    themes_dir = machine.succeed("echo $(dirname $(readlink -f $(command -v qylock)))/../share/qylock/themes").strip()
    themes = machine.succeed(f"cd {themes_dir} && for m in */Main.qml; do echo ${{m%/Main.qml}}; done").split()
    print(themes)
    assert len(themes) > 1

    # pam_unix logs each wrong password it checks.
    failures = "journalctl -b | grep -c 'pam_unix(qylock:auth): authentication failure'"
    for theme in themes:
        start_lock(f"--theme {theme}")
        wait_locked()
        machine.sleep(3)
        before = int(machine.execute(failures)[1])
        machine.send_chars("wrong\n")
        machine.wait_until_succeeds(f"[ $({failures}) -gt {before} ]", timeout=timedelta(seconds=15))
        machine.sleep(3)  # pam_unix's fail delay, then the theme shows it
        assert hypr_locked() and lock_running(), theme
        machine.screenshot(f"wrong-{theme}")
        unlock_with_password()
