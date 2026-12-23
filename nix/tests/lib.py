# Helpers shared by the tests (prepended to each script).
import shlex
from datetime import timedelta


def alice(cmd: str) -> str:
    """A shell command run as alice inside her Hyprland session."""
    env = (
        "export XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=wayland-1"
        " HYPRLAND_INSTANCE_SIGNATURE=$(ls /run/user/1000/hypr | head -1);"
    )
    return f"su - alice -c {shlex.quote(env + ' ' + cmd)}"


def hypr_locked() -> bool:
    out = machine.succeed(alice("hyprctl --instance 0 locked")).strip()
    assert out in ("true", "false"), out
    return out == "true"


def wait_locked(locked: bool = True, timeout: int = 30) -> None:
    want = "true" if locked else "false"
    try:
        machine.wait_until_succeeds(
            alice(f"[ $(hyprctl --instance 0 locked) = {want} ]"),
            timeout=timedelta(seconds=timeout),
        )
    except Exception:
        machine.screenshot("wait-locked-failed")
        print(machine.execute("cat /tmp/qylock.log")[1])
        raise


def lock_running() -> bool:
    # [q]: don't match this pgrep's own command line.
    return machine.execute("pgrep -f '[q]uickshell -p'")[0] == 0


def wait_lock_exited() -> None:
    machine.wait_until_fails("pgrep -f '[q]uickshell -p'", timeout=timedelta(seconds=15))


def unlock_with_password() -> None:
    machine.send_chars("foobar\n")
    wait_locked(False)
    wait_lock_exited()


def start_lock(args: str = "", log: str = "/tmp/qylock.log") -> None:
    machine.succeed(alice(f"qylock {args} >{log} 2>&1 &"))


def boot() -> None:
    machine.start()
    machine.wait_for_file("/run/user/1000/wayland-1", timeout=120)
    machine.wait_until_succeeds(alice("hyprctl --instance 0 version"))
    # Let the session settle before input goes to it.
    machine.sleep(3)
