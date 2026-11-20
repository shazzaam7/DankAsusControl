import QtQuick
import qs.Common

QtObject {
    // Async dependency gate: done(null) allows activation, done({title, details}) blocks it.
    // Reports the first missing piece so the message names the actual problem:
    // asusctl, busctl, a running asusd, or an outdated asusctl.
    function check(done) {
        var probe = "missing=''"
            + "; command -v asusctl >/dev/null 2>&1 || missing=asusctl"
            + "; if [ -z \"$missing\" ]; then command -v busctl >/dev/null 2>&1 || missing=busctl; fi"
            + "; if [ -z \"$missing\" ]; then busctl --system status xyz.ljones.Asusd >/dev/null 2>&1 || missing=asusd; fi"
            + "; if [ -z \"$missing\" ]; then"
            + " v=$(asusctl info 2>/dev/null | sed -n 's/^Software version: *//p' | cut -d. -f1);"
            + " case \"$v\" in ''|*[!0-9]*) : ;; *) [ \"$v\" -ge 6 ] || missing=asusctl-6 ;; esac;"
            + " fi"
            + "; printf '%s\\n' \"$missing\"";

        Proc.runCommand("dankAsusControlCenter.depCheck", ["sh", "-c", probe], (stdout, exitCode) => {
            var missing = String(stdout == null ? "" : stdout).trim();
            if (!missing) {
                done(null);
                return;
            }
            var details;
            switch (missing) {
            case "asusctl":
                details = "asusctl is not installed. Install asusctl 6.x, then re-enable this plugin.";
                break;
            case "busctl":
                details = "busctl (systemd) is not installed. It is needed to read and write the Aura and nvidia-powerd D-Bus properties.";
                break;
            case "asusd":
                details = "asusd is not running or not reachable on the system bus. Start the asusd daemon, then re-enable this plugin.";
                break;
            case "asusctl-6":
                details = "asusctl 6.x is required. Update asusctl, then re-enable this plugin.";
                break;
            default:
                details = "Missing dependency: " + missing;
            }
            done({
                title: "ASUS Control Center cannot start",
                details: details
            });
        });
    }
}
