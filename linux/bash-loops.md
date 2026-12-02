# loops



Here are the common ways to do this. Replace `your_command` with the command you want to run.

**Option 1: `while read` loop (most robust)**

```bash
#!/usr/bin/env bash
# run_lines.sh - run a command once per line of a file.
# Usage: ./run_lines.sh test.txt

# Exit with an error if no file argument is given
if [ -z "$1" ]; then
    echo "Usage: $0 <file>" >&2
    exit 1
fi

file="$1"

# IFS= preserves leading/trailing whitespace
# -r prevents backslash interpretation
# The "|| [ -n "$line" ]" part handles a last line with no trailing newline
while IFS= read -r line || [ -n "$line" ]; do
    # Skip empty lines
    [ -z "$line" ] && continue

    # Quote "$line" so spaces in a line stay a single argument
    your_command "$line"
done < "$file"
```

Make it executable and run it:

```bash
chmod +x run_lines.sh
./run_lines.sh test.txt
```

**Option 2: one-liner with `xargs`**

```bash
#!/usr/bin/env bash
# one_liner.sh - run a command once per line using xargs.
# -d '\n' splits on newlines only (so spaces in a line are preserved)
# -n 1 passes one line per command invocation

xargs -d '\n' -n 1 your_command < test.txt
```

**Option 3: `mapfile` / array (if you need the lines in memory)**

```bash
#!/usr/bin/env bash
# array_loop.sh - read all lines into an array, then loop over them.

# Read each line of test.txt into the array "lines"
mapfile -t lines < test.txt

# Loop over every element, quoting to keep each line as one argument
for line in "${lines[@]}"; do
    your_command "$line"
done
```

**Notes**

- **Quote `"$line"`**: otherwise lines containing spaces get split into multiple arguments.
- **Avoid `for line in $(cat test.txt)`**: it splits on every whitespace, not just newlines, so lines with spaces break apart.
- **Commands that read stdin** (like `ssh`, `ffmpeg`): inside a `while read` loop they can swallow the rest of the file. Add `< /dev/null` to the command, or use `-n` for ssh, e.g. `ssh -n host "$line"`.
- **Windows line endings**: if the file came from Windows, strip carriage returns with `tr -d '\r' < test.txt` or `dos2unix test.txt`.
- **Parallel execution**: use `xargs -d '\n' -n 1 -P 4 your_command < test.txt` to run 4 at a time.

If you tell me the actual command you're running, I can tailor the script to it.
