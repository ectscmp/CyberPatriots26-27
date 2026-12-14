#!/bin/bash

# Installing important packages
sudo apt install -y stacer
sudo apt install -y gedit
sudo apt-get install -y ufw
sudo apt install -y gnome-system-tools
sudo apt install -y libpam-pwquality

# Updates and update config
make_backup /etc/apt/sources.list
sudo tee /etc/apt/sources.list << 'EOF'
deb https://deb.debian.org/debian bookworm main
deb https://deb.debian.org/debian bookworm-updates main
deb https://security.debian.org/debian-security bookworm-security main
EOF

make_backup /etc/apt/apt.conf.d/20auto-upgrades
sudo tee /etc/apt/apt.conf.d/20auto-upgrades << 'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF

sudo sed -i.bak -E 's/^root:x:0:0:root:\/root:\/bin\/bash/root:x:0:0:root:\/root:\/usr\/sbin\/nologin/' /etc/passwd

sudo apt update && sudo apt upgrade -y


USERS=$( awk -F: '$3 >= 1000 && $3 <2000 {print $0}' /etc/passwd)
PASSWORD='3CTS_t3@mp@$$w0rd!!'


# Creating reports
read -a shell_user -p "What is the name of the account you are on? "
awk -F: -v username="$shell_user" '$3 < 1000 && $NF != "/bin/false" && $NF != "/usr/sbin/nologin" && $NF != "/bin/sync" {print $0 > ("/home/" username "/Desktop/unusualuid.txt")}' /etc/passwd
sudo crontab -l | cat >> "/home/$shell_user/Desktop/cronjobs.txt"
sudo find /home -type f \( -name "*.mp3" -o -name "*.mp4" -o -name "*.png" -o -name "*.jpg" \) | sudo tee -a >> "/home/$shell_user/Desktop/unauthorizedfiletypes.txt"
echo "Reports created on your desktop."



echo

read -a admins -p "Enter the list of authorized admins seperated by spaces: "
read -a auth_users -p "Enter the list of authorized users seperated by spaces: "

check_user_existing(){
    local name=$1
    local search=$(printf '%s\n' "$USERS" |  awk -F: -v name="$name" '$1 == name {print $1}')
    if [[ "$search" != "$name" ]]; then
        echo  "not an existing user: $name"
        return 1
    else
        echo "$name is a user"
        return 0
    fi
}

create_user(){
    local username=$1
    sudo useradd -m -U -s /bin/bash "$username"
    sudo chage -l "$username"
}


make_backup(){
    local file=$1
    $(sudo cp $file $file.bak)
}

# Account policies
if grep -qE '^[[:space:]]*PASS_MIN_DAYS[[:space:]]+' "/etc/login.defs"; then 
	sudo sed -i.bak -E 's/^[[:space:]]*PASS_MIN_DAYS[[:space:]]+.*/PASS_MIN_DAYS 7/' "/etc/login.defs"
else
    make_backup /etc/login.defs
	echo "PASS_MIN_DAYS 7" | sudo tee -a "/etc/login.defs" > /dev/null
fi
sudo sed -i.bak '/pam_pwquality\.so/ s/$/ minlen=12/' /etc/pam.d/common-password
sudo sed -i.bak -E 's/^auth[[:space:]]\[success=1 default=ignore\][[:space:]]pam_unix.so[[:space:]]nullok/auth	[success=1 default=ignore]	pam_unix.so/' "/etc/pam.d/common-auth"

make_backup /usr/share/pam-configs/faillock
sudo tee /usr/share/pam-configs/faillock > /dev/null <<'EOF'
Name: Lockout_on_failed_logins
Default: no
Priority: 0
Auth-Type: Primary
Auth:
    [default=die] pam_faillock.so authfail
EOF
sudo pam-auth-update --enable faillock

make_backup /usr/share/pam-configs/faillock_reset
sudo tee /usr/share/pam-configs/faillock_reset > /dev/null <<'EOF'
Name: Reset_lockout_on_success
Default: no
Priority: 0
Auth-Type: Additional
Auth:
    required pam_faillock.so authsucc
EOF
sudo pam-auth-update --enable faillock_reset

make_backup /usr/share/pam-configs/faillock_notify
sudo tee /usr/share/pam-configs/faillock_notify > /dev/null <<'EOF'
Name: Notify_on_account_lockout
Default: no
Priority: 1024
Auth-Type: Primary
Auth:
    requisite pam_faillock.so preauth
EOF
sudo pam-auth-update --enable faillock_notify

# Root user config
sudo sed -i.bak -E 's/^PermitRootLogin[[:space:]]+.*/PermitRootLogin no/' /etc/ssh/sshd_config

# Handling Ipv4
sudo sed -i.bak -E 's/^net.ipv4.ip_forward=+.*/net.ipv4.ip_forward=0/' "/etc/sysctl.conf"
sudo sed -i.bak -E 's/^net.ipv4.tcp_syncookies=+.*/net.ipv4.tcp_syncookies=1/' "/etc/sysctl.conf"
sudo sysctl --system

# Changing shadow permissions
sudo chmod 640 /etc/shadow

# Handling required users and admins
echo "Admins:"

for username in "${admins[@]}"; do
    if ! check_user_existing "$username"; then
        create_user "$username"
        echo "$username now exists"
    fi
    if [[ "$(groups "$username" | grep -o sudo)" != "sudo" ]]; then
        echo "user $username is supposed to be an admin"
        sudo usermod -aG sudo "$username"
        echo "$username is now an admin"
    else
        echo "$username already exists and has admin privileges"
    fi
    echo "$username:$PASSWORD" | sudo chpasswd
    echo "$username's password has been changed"
    USERS=$(printf '%s\n' "$USERS" | awk -F: -v username="$username" '$1 != username')
    echo
done

echo "Users:"

for username in "${auth_users[@]}"; do
    if ! check_user_existing "$username"; then
        create_user "$username"
        echo "$username now exists"
    fi
    if [[ "$(groups "$username" | grep -o sudo)" == "sudo" ]]; then
        echo "user $username is NOT supposed to be an admin"
        sudo deluser "$username" sudo
        echo "sudo group removed from $username"
    fi
    echo "$username:$PASSWORD" | sudo chpasswd
    echo "$username's password has been changed"
    USERS=$(printf '%s\n' "$USERS" | awk -F: -v username="$username" '$1 != username')
    echo
done

# Culling detected but non-authorized users
IFS=$'\n'
for user in $USERS; do
    username=$(printf '%s\n' "$user" | awk -F: '{print$1}')
    sudo userdel -r "$username"
done
unset IFS

# Disabling guest account
sudo mkdir -p /etc/lightdm/lightdm.conf.d/
sudo tee /etc/lightdm/lightdm.conf.d/50-no-guest.conf > /dev/null <<'EOF'
[Seat:*]
allow-guest=false
EOF

# FTP handling
read -a prompt -p "Does the readme require FTP? (y/n) "
if [[ "$prompt" == "y" ]]; then
    sudo apt install -y vsftpd
    sudo systemctl start vsftpd
else
    sudo systemctl stop vsftpd
    sudo apt purge vsftpd
fi

# Setting up firewall
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw --force enable

# SSH handling
read -a prompt -p "Does the readme require ssh? (y/n) "
if [[ "$prompt" == "y" ]]; then
    sudo apt install -y openssh-server openssh-client
    sudo ufw allow ssh
else
    sudo ufw deny ssh
    sudo apt purge openssh-server openssh-client
fi

# HTML/Apache handling
read -r -p "Is this a web server? (y/n) " prompt
if [[ "$prompt" == "y" ]]; then
    sudo apt install -y apache2
    sudo systemctl start apache2
else
    sudo systemctl stop apache2
    sudo apt purge -y apache2
fi

# Clearing useless packages
sudo apt autoremove
