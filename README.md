# CGIBashScripts
A repository for storing bash scripts of common use at CGI.

# Dependencies
These repos need to be cloned to your home folder in the following way in order for all scripts to work:
```bash
cd ~/
git clone https://github.com/tavinus/cloudsend.sh
```

# Usage
In the terminal:
```bash
cd ~/ # go to your home folder
git clone https://github.com/CGI-NRM/CGIBashScripts # clone down this repo
cd CGIBashScripts/ # navigate to it
```
In this folder, edit the file `.cgi_user_settings.sh` and add your specifics (it can also be stored in your home folder). Then, in the terminal:
```bash
source ~/CGIBashScripts/cgi_scripts.sh
```
This will make the aliases and functions available to you in your session.
To make them persistently available, add the line `source ~/CGIBashScripts/cgi_scripts.sh` to your `.bashrc`. If unsure how to, simply do (exactly like this):
```bash
echo "source ~/CGIBashScripts/cgi_scripts.sh" >> ~/.bashrc
```

## Help
For a brief help message (work in progress) simply do:
```bash
cgi_help
```

## HPC Tricks
If you are using Arrhenius you might get sick of entering your password or your 2FA code (all the time). Thankfully, there are ways to ease this pain.
### Create a private/public key and remove the need to enter your password
Instead of entering your password every time you can teach Arrhenius that your computer can be trusted. To do achieve this, simply:
```bash
cd # go to home directory
mkdir -p .ssh # create .ssh dir if not present
cd .ssh
ssh-keygen -t ed25519 -C ~/.ssh/id-ed25519 # generate key
ssh-copy-id -i .ssh/id_ed25519.pub  [user]@login.hpc.arrhenius.naiss.se # switch [user] to your Arrhenius user
```

### Extend the time of authentication
You can set up your ssh so that it communicates with the HPC and keeps you verified for longer, even if you exit the HPC login node.
```bash
cd # go to hmoe directory
mkdir .ssh/sockets
chmod 700 .ssh/sockets
vim .ssh/config # or nano or any other text editor
```
Enter this text, but replace `[user]` with your Arrhenius user:
```bash
Host arrhenius login.hpc.arrhenius.naiss.se
    HostName login.hpc.arrhenius.naiss.se
    User [user]
    ControlMaster auto
    ControlPath ~/.ssh/sockets/%r@%h-%p
    ControlPersist 10h # ssh -O exit arrhenius to quit
```
Save and then you can login using:
```bash
ssh arrhenius
```
If you exit and login again, you should not need to authenticate again (for 10 hours, or until connection breaks). If you have any issues, manually close the connection using:
```bash
ssh -O exit arrhenius
```
