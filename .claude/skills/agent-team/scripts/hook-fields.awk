# Prints agent, target and working directory from a hook call, one per line. Load after json.awk.
{ text = text $0 "\n" }
END {
    if (!json_parse(text)) exit 1
    target = JV["tool_input|file_path"]; if (target == "") target = JV["tool_input|notebook_path"]
    if ((JV["agent_type"] target JV["cwd"]) ~ /\n/) exit 1
    print JV["agent_type"]; print target; print JV["cwd"]
}
