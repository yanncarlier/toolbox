# sharedfiles



**Use a shared group (best for frequent editing):** Create a group, add both users to it, and grant group read/write access so you don't have to type `sudo` every time:

```
sudo groupadd sharedfiles
sudo usermod -aG sharedfiles youruser
sudo usermod -aG sharedfiles newuser
sudo chgrp -R sharedfiles /home/newuser/files
sudo chmod -R g+rwX /home/newuser/files
sudo find /home/newuser/files -type d -exec chmod g+s {} +

```

