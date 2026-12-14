#!/bin/bash

# Installing important packages
sudo apt install stacer
sudo apt install -y gedit
sudo apt-get install -y ufw
sudo apt install gnome-system-tools

sudo apt update && sudo apt upgrade

USERS=$( awk -F: '$3 >= 1000 && $3 <2000 {print $0}' /etc/passwd)
PASSWORD='3CTS_t3@mp@$$w0rd!!'

# Creating "non-user with shell" report
read -a shell_user -p "What is the name of the account you are on? "
awk -F: -v username="$shell_user" '$3 < 1000 && $NF != "/bin/false" && $NF != "/usr/sbin/nologin" && $NF != "/bin/sync" {print $0 > ("/home/" username "/Desktop/output.txt")}' /etc/passwd
echo "Report created on your desktop."
echo $(cat "/home/$shell_user/Desktop/output.txt")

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
}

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
    sudo chage -l "$username"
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
    sudo chage -l "$username"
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

# FTP handling
read -a prompt -p "Does the readme require FTP? (y/n) "
if [[ "$prompt" == "y" ]]; then
    sudo apt install vsftpd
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
    sudo apt install openssh-server openssh-client
    sudo ufw allow ssh
else
    sudo ufw deny ssh
    sudo apt purge openssh-server openssh-client
fi

# Clearing useless packages
sudo apt autoremove
