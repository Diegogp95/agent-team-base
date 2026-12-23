# Checks agent files against the ownership map and settings. Load after json.awk.
# Arguments: agent files. Environment: ROOT (project root), PLUGIN (plugin folder).
# Agents in PLUGIN/agents/ are named <plugin name>:<file name>; the others are named after their file.
function problem(text) { print text; BAD = 1 }
function finish(   i, name) {
    if (id == "") return
    if (dashes < 2) problem(id ": missing frontmatter.")
    for (i = 1; i <= nf; i++) if (field[need[i]] == "") problem(id ": missing field '" need[i] "'.")
    for (i = 1; i <= ns; i++) if (!(section[i] in seen)) problem(id ": missing section '" section[i] "'.")
    if (field["name"] != base) problem(id ": 'name' must match the file name.")
    if (!(("- " field["version"] ":") in logged)) problem(id ": version " field["version"] " is not in its change log.")
    name = ROOT "/" field["policy"]
    if (field["policy"] != "" && (getline line < name) < 0) problem(id ": policy '" field["policy"] "' does not exist.")
    close(name)
    if (JT["agents|" id] != "[") problem(id ": not in the ownership map.")
    if (id != "orchestrator" && field["tools"] ~ /(^|[ ,])Agent([ ,(]|$)/) problem(id ": only the orchestrator can have the Agent tool.")
    tools[id] = field["tools"]
}
BEGIN {
    ROOT = ENVIRON["ROOT"]; PLUGIN = ENVIRON["PLUGIN"]
    if (!json_file(PLUGIN "/.claude-plugin/plugin.json") || JV["name"] == "") problem("plugin: .claude-plugin/plugin.json has no name.")
    PREFIX = JV["name"] ":"
    split("", JT); split("", JV)
    nf = split("name description version layer tools model effort policy", need, " ")
    ns = split("Purpose|Reads|Forbidden|Autonomy|Requires approval for|Receives from / delivers to|Verification|Activity|Change log", section, "|")
    if (!json_file(ROOT "/.claude/settings.json") || JV["agent"] != "orchestrator") problem("settings: 'agent' must be 'orchestrator'.")
    split("", JT); split("", JV)
    if (!json_file(ROOT "/.claude/ownership.json")) { problem("ownership map: invalid JSON."); exit 1 }
}
FNR == 1 {
    finish(); base = FILENAME; sub(/.*\//, "", base); sub(/\.md$/, "", base)
    id = index(FILENAME, PLUGIN "/agents/") == 1 ? PREFIX base : base
    dashes = 0; split("", field); split("", seen); split("", logged)
}
{ sub(/\r$/, "") }
$0 == "---" && (FNR == 1 || dashes == 1) { dashes++; next }
dashes == 1 && match($0, /^[A-Za-z_-]+:/) { key = substr($0, 1, RLENGTH - 1); value = substr($0, RLENGTH + 1); gsub(/^[ \t]+|[ \t]+$/, "", value); field[key] = value }
dashes == 2 && /^## / { seen[substr($0, 4)] = 1 }
dashes == 2 && /^- [0-9]+\.[0-9]+\.[0-9]+: / { logged["- " substr($2, 1)] = 1 }
END {
    finish()
    list = tools["orchestrator"]
    if (match(list, /Agent\([^)]*\)/)) { count = split(substr(list, RSTART + 6, RLENGTH - 7), names, /[ ,]+/); for (i = 1; i <= count; i++) callable[names[i]] = 1 }
    for (n = 1; n <= JN; n++) {
        parts = split(JK[n], part, "|")
        if (part[1] == "agents" && parts == 2) {
            name = part[2]
            if (!(name in tools)) problem("ownership map: '" name "' has no agent file.")
            if (name != "orchestrator" && !(name in callable)) problem("orchestrator: Agent(...) does not list '" name "'.")
            delete callable[name]
        }
        if (JT[JK[n]] == "s" && JK[n] ~ /^(agents|shared)\|/ && claimed[JV[JK[n]]]++) problem("ownership map: '" JV[JK[n]] "' is claimed more than once.")
    }
    for (name in callable) problem("orchestrator: Agent(...) lists '" name "', which is not in the ownership map.")
    if (JT["agents|" JV["defaultOwner"]] != "[") problem("ownership map: the default owner is not an agent.")
    exit BAD
}
