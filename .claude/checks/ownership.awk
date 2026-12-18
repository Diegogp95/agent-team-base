# Ownership rules. Load after json.awk. Input: one repository path per line, with "/".
# Environment: MAP (map file), AGENT (empty = only report paths without an owner), IGNORE_CASE (1 or 0).
# Prints one line per problem. The most specific (longest) matching prefix wins.
function add_rule(prefix, owner) { RP[++RN] = ICASE ? tolower(prefix) : prefix; RO[RN] = owner }
function path_owner(path,   i, best, len, owner, hit) {
    if (ICASE) path = tolower(path)
    len = -1; owner = JV["defaultOwner"]
    for (i = 1; i <= RN; i++) {
        hit = RP[i] ~ /\/$/ ? index(path, RP[i]) == 1 : path == RP[i]
        if (hit && length(RP[i]) > len) { len = length(RP[i]); owner = RO[i] }
    }
    return owner
}
BEGIN {
    ICASE = ENVIRON["IGNORE_CASE"] == "1"; AGENT = ENVIRON["AGENT"]
    if (!json_file(ENVIRON["MAP"]) || JT["agents"] != "{" || JV["defaultOwner"] == "") { print "The ownership map cannot be read."; BAD = 1; exit 1 }
    for (n = 1; n <= JN; n++) {
        parts = split(JK[n], part, "|")
        if (JT[JK[n]] != "s") continue
        if (part[1] == "agents" && parts == 3) add_rule(JV[JK[n]], part[2])
        if (part[1] == "shared" && parts == 2) add_rule(JV[JK[n]], "*")
        if (part[1] == "explicitOwnerRequired" && parts == 2) add_rule(JV[JK[n]], "")
    }
    if (AGENT != "" && JT["agents|" AGENT] != "[") { print "Agent '" AGENT "' is not in .claude/ownership.json."; BAD = 1; exit 1 }
}
{
    owner = path_owner($0)
    if (owner == "") { print "'" $0 "' has no owner. Assign it in .claude/ownership.json first."; BAD = 1 }
    else if (AGENT != "" && owner != "*" && owner != AGENT) { print "'" $0 "' belongs to '" owner "', not to '" AGENT "'."; BAD = 1 }
}
END { exit BAD }
