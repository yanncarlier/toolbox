# Linux Server Security Commands

## System Updates

```bash
sudo apt update && sudo apt upgrade -y
```

```bash
sudo dnf update -y
```

```bash
sudo apt install unattended-upgrades
sudo dpkg-reconfigure --priority=low unattended-upgrades
```

## Remove Unnecessary Packages

```bash
sudo apt autoremove
```

```bash
apt-cache pkgnames
```

```bash
sudo apt purge --auto-remove [packagename]
```

## Create Non-Root User

```bash
sudo adduser username
sudo usermod -aG sudo username
```

## SSH Hardening

```bash
sudo nano /etc/ssh/sshd_config
```

```
PermitRootLogin no
PasswordAuthentication no
Port 717
```

```bash
sudo systemctl restart ssh
```

```bash
ssh username@server_ip -p 717
```

## SSH Keys

```bash
ssh-keygen -t rsa -b 4096
```

```bash
ssh-copy-id username@your-server-ip
```

## Fail2ban

```bash
sudo apt install fail2ban
```

```bash
sudo nano /etc/fail2ban/jail.local
```

```
[sshd]
enabled = true
maxretry = 3
bantime = 3600

[DEFAULT]
banaction = ufw
banaction_allports = ufw
```

```bash
sudo systemctl restart fail2ban
```

## UFW Firewall

```bash
sudo apt install ufw
```

```bash
sudo ufw allow 717/tcp
```

```bash
sudo ufw enable
```

```bash
sudo ufw status
```

```bash
sudo nano /etc/ufw/before.rules
```

```
-A ufw-before-input -p icmp --icmp-type echo-request -j DROP
```

```bash
sudo ufw reload
```

## Password Rules

```bash
sudo nano /etc/login.defs
```

```
PASS_MAX_DAYS 90
PASS_MIN_DAYS 7
PASS_WARN_AGE 14
```

## Check Empty Passwords

```bash
sudo awk -F: '($2 == "") {print}' /etc/shadow
```

## Audit Weak Passwords (John the Ripper)

```bash
sudo apt install john
```

```bash
sudo unshadow /etc/passwd /etc/shadow > /tmp/audit.txt
sudo john /tmp/audit.txt
sudo john --show /tmp/audit.txt
```

## Logwatch

```bash
sudo apt install logwatch
```

```bash
sudo nano /usr/share/logwatch/default.conf/logwatch.conf
```

## Auditd

```bash
sudo apt install auditd
```

```bash
sudo service auditd start
```

```bash
sudo auditctl -w /etc/passwd -p war -k password-file
```

## Secure Apache

```bash
sudo nano /etc/apache2/apache2.conf
```

```
ServerTokens Prod
ServerSignature Off
Header always unset X-Powered-By
TraceEnable Off
```

```bash
sudo systemctl restart apache2
```

## SELinux / AppArmor

```bash
sestatus
```

```bash
sudo aa-status
```

## GRUB Password

```bash
sudo /sbin/grub-md5-crypt
```

```bash
sudo nano /boot/grub/grub.conf
```

```
password --md5 [hash]
```

## Disable USB Ports

```bash
sudo nano /etc/modprobe.d/block_usb.conf
```

```
install usb-storage /bin/true
```
