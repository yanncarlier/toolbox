# Linux notes



SSH config:

```
echo 'PasswordAuthentication no' >> /etc/ssh/sshd_config
echo 'PermitRootLogin no' >> /etc/ssh/sshd_config

sudo systemctl restart ssh
```

View SSH service logs:

```
sudo journalctl -u ssh
```

Count failed login attempts for non-existent users:

```
sudo journalctl -u ssh | grep -c "Invalid user"
```

List and count the most tried invalid usernames:

```
sudo journalctl -u ssh | grep "Invalid user" | awk '{print $8}' | sort | uniq -c | sort -rn
```

Count login attempts against the root user:

```
sudo journalctl -u ssh | grep -c "Authenticating user root"
```

Count unique attacking IP addresses (for invalid users):

```
sudo journalctl -u ssh | grep "Invalid user" | awk '{print $10}' | sort -u | wc -l
```

Install whois and look up IP ownership:

```
sudo apt install whois
whois <IP_ADDRESS>
```

Find the server's network interface name:

```
ip a
```

Monitor incoming traffic/port scans on unused ports:

```
sudo tcpdump -i ens5 -n not port 22 and not port 80 and not port 443
```

Watch live Nginx web access logs:

```
sudo tail -f /var/log/nginx/access.log
```

Check for any web requests that returned an HTTP 200 (OK) status across current and rotated logs:

```
sudo awk '$9 == 200' /var/log/nginx/access.log*
```

Verify which SSH logins actually succeeded:

```
sudo journalctl -u ssh | grep "Accepted"
```



`ss` — inspect the network stack Faster, richer replacement for `netstat`; talks to the kernel via Netlink instead of parsing `/proc`.

```bash
ss -tulpn      # listening services overview
ss -ant        # established TCP sessions
```
Useful for: unexpected outbound connections, service verification, connection leaks, incident response.

`lsof` — everything is a file Exposes file descriptors held by processes (sockets, pipes, devices, directories, libraries).

```bash
lsof -p <PID>       # files opened by a process
lsof -i :443        # process owning a port
lsof | grep deleted # deleted files still held open (disk space leaks)
```

`journalctl` — structured system logging Centralized systemd journal instead of hunting through `/var/log`.

```bash
journalctl -u nginx             # logs for a specific service
journalctl --since "30 minutes ago"
journalctl -b                   # current boot
```

`vmstat` — memory problems rarely look like memory problems

```bash
vmstat 1
```
Key columns:
- `r` — runnable processes
- `b` — blocked processes
- `si` / `so` — swap in / out
- `wa` — I/O wait

High swap activity can mimic CPU saturation but is actually memory pressure.

`dmesg` — listen to the kernel

```bash
dmesg -T | tail
```
Look for: hardware failures, disk I/O errors, OOM kills, driver issues, filesystem problems, network device resets.

`find` — more than file search

```bash
find /var/log -mtime -1        # modified in last day
find / -type f -size +500M     # large files
find /home -user alice         # files owned by a user
```

`xargs` — turn output into workflows

```bash
find . -name "*.log" | xargs grep "ERROR"
find . -type d -empty | xargs rmdir
```

`tee` — observe without interrupting

```bash
journalctl -u nginx | tee errors.log
```
Writes to terminal and file simultaneously.

`watch` — continuous observation

```bash
watch -n 2 "ss -ant"
watch -n 1 "free -h"
```
Runs a command repeatedly at fixed intervals.

`diff` — compare before assuming

```bash
diff nginx.conf nginx.conf.backup
```
Quickly spots configuration drift.

`env` — your runtime configuration

```bash
env
```
Check environment variables early when debugging containers, CI/CD, or systemd services — missing secrets/paths are a common root cause.

🧠 Memory Management (16GB Swap Setup) Recreate Swapfile

```bash
sudo swapoff -a
sudo rm -f /swapfile
sudo fallocate -l 16G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
```

Enable Persistence Check current mounts:

```bash
cat /etc/fstab
```

Append this line to `/etc/fstab`:

```text
/swapfile none swap sw 0 0
```

Optimize Swappiness Set swappiness to 10 (reduces disk writing):

```bash
echo 'vm.swappiness=10' | sudo tee /etc/sysctl.d/99-swappiness.conf && sudo sysctl -p
```

------

⚙️ System Maintenance & Automation Manual Update Command

```bash
sudo apt update -y && sudo apt upgrade -y && sudo apt autoremove -y && sudo apt clean && sudo snap refresh
```

Automated Nightly Cron Job Check current system cron tasks:

```bash
cat /etc/crontab
```

Add this line to `/etc/crontab` to run updates daily at 3:00 AM:

```text
0 3 * * * root apt update -y && apt upgrade -y && apt autoremove -y && apt clean && snap refresh
```

------

🟢 Node.js Management via 'n' Installation Steps

```bash
# 1. Install bootstrap Node/NPM
sudo apt update && sudo apt install -y nodejs npm

# 2. Install 'n' manager globally
sudo npm install -g n

# 3. Install latest LTS Node release
sudo n lts

# 4. Purge bootstrap packages to prevent conflicts
sudo apt remove -y nodejs npm && sudo apt autoremove -y

# 5. Relaunch shell and verify
exec bash
node -v
```

Future Upgrades To upgrade Node in the future, simply run:

```bash
sudo n lts
```

------

🧹 Project Cleanup (Remove Virtual Envs & Node Modules) Dry Run (List Targets)

```bash
find . \( -name ".venv" -o -name "node_modules" \) -type d -prune -print
```

Delete Targets

```bash
find . \( -name ".venv" -o -name "node_modules" \) -type d -prune -exec rm -rf {} +
```

------

🎞️ Duplicate Video Finder (`fdupes`) Scan and List Duplicates

```bash
fdupes -r Videos/
```

Delete Duplicates Automatically *Keeps the first file, deletes the rest without prompting:*

```bash
fdupes -rdN Videos/
```

------

du -sh ~/.[^.]* * | sort -h


Here are one-liners that append `.txt` to every file in the current directory (change `.txt` to whatever you need):

```bash
for f in *; do [ -f "$f" ] && mv -- "$f" "$f.txt"; done
```

Only files that have no extension yet:

```bash
find . -maxdepth 1 -type f ! -name '*.*' -exec sh -c 'mv -- "$1" "$1.txt"' _ {} \;
```

Using `rename` (the Perl version, common on Debian/Ubuntu):

```bash
rename 's/$/.txt/' *
```

Add `-n` to `rename` (or `echo` before `mv`) to preview the changes first.



 Change "_" in the files names to "-" recursively

```
find . -depth -name '*_*' -execdir bash -c 'for f; do mv -n -- "$f" "${f//_/-}"; done' _ {} +
```





