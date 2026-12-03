pragma Singleton
import Quickshell

// Debug switches: HAZE_DBG=text,handlers,palette,glass,theme qs -c haze
Singleton {
    readonly property string raw: Quickshell.env("HAZE_DBG") || ""
    function has(n) { return raw.split(",").indexOf(n) >= 0 }
}
