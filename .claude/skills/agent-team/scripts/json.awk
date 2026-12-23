# Minimal JSON reader for any POSIX awk. json_parse(text) fills:
#   JT[path] = type ("{", "[", "s" or "v"), JV[path] = value, JK[1..JN] = paths in order.
# Path segments are joined with "|"; array items are numbered from 1.
function json_ws() { sub(/^[ \t\r\n]+/, "", JS) }
function json_fail() { JERR = 1 }
function json_string(   s) {
    if (!match(JS, /^"([^"\\]|\\.)*"/)) { json_fail(); return "" }
    s = substr(JS, 2, RLENGTH - 2); JS = substr(JS, RLENGTH + 1)
    return s
}
function json_value(path,   c, n, key) {
    if (JERR) return
    json_ws(); c = substr(JS, 1, 1); JK[++JN] = path
    if (c == "{" || c == "[") {
        JT[path] = c; JS = substr(JS, 2); json_ws()
        if (substr(JS, 1, 1) == (c == "{" ? "}" : "]")) { JS = substr(JS, 2); return }
        while (!JERR) {
            if (c == "{") {
                json_ws(); key = json_string(); json_ws()
                if (substr(JS, 1, 1) != ":") { json_fail(); return }
                JS = substr(JS, 2)
            } else key = ++n
            json_value(path == "" ? key : path "|" key); json_ws()
            if (substr(JS, 1, 1) == ",") { JS = substr(JS, 2); continue }
            if (substr(JS, 1, 1) == (c == "{" ? "}" : "]")) { JS = substr(JS, 2); return }
            json_fail()
        }
    } else if (c == "\"") { JT[path] = "s"; JV[path] = json_unescape(json_string()) }
    else if (match(JS, /^(-?[0-9][0-9.eE+-]*|true|false|null)/)) {
        JT[path] = "v"; JV[path] = substr(JS, 1, RLENGTH); JS = substr(JS, RLENGTH + 1)
    } else json_fail()
}
function json_parse(text) {
    JS = text; JN = 0; JERR = 0; json_value(""); json_ws()
    if (JS != "") json_fail()
    return !JERR
}
function json_hex(h,   i, d, n) {
    if (length(h) != 4) { json_fail(); return 0 }
    for (i = 1; i <= 4; i++) { d = index("0123456789abcdef", tolower(substr(h, i, 1))); if (!d) json_fail(); n = n * 16 + d - 1 }
    return n
}
function json_utf8(c) {
    if (c < 128) return sprintf("%c", c)
    if (c < 2048) return sprintf("%c%c", 192 + int(c / 64), 128 + c % 64)
    if (c < 65536) return sprintf("%c%c%c", 224 + int(c / 4096), 128 + int(c / 64) % 64, 128 + c % 64)
    return sprintf("%c%c%c%c", 240 + int(c / 262144), 128 + int(c / 4096) % 64, 128 + int(c / 64) % 64, 128 + c % 64)
}
function json_unescape(s,   out, i, c, code, low) {
    while ((i = index(s, "\\")) > 0) {
        out = out substr(s, 1, i - 1); c = substr(s, i + 1, 1); s = substr(s, i + 2)
        if (c == "n") out = out "\n"
        else if (c == "t") out = out "\t"
        else if (c == "r") out = out "\r"
        else if (c == "b") out = out "\b"
        else if (c == "f") out = out "\f"
        else if (c == "u") {
            code = json_hex(substr(s, 1, 4)); s = substr(s, 5)
            if (code >= 55296 && code < 56320 && substr(s, 1, 2) == "\\u") {
                low = json_hex(substr(s, 3, 4)); s = substr(s, 7)
                code = 65536 + (code - 55296) * 1024 + low - 56320
            }
            if (code == 0) json_fail()
            else out = out json_utf8(code)
        } else out = out c
    }
    return out s
}
function json_file(file,   line, text, status) {
    while ((status = (getline line < file)) > 0) text = text line "\n"
    close(file)
    return status == 0 && json_parse(text)
}
