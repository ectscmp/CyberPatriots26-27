# The goal of this script was oriented towards removing certain users and making certain users have no shell.
# I never got to finish it so this is currently bugged and should not be relied on. Its pretty useless so dont invest time into working on it.

#!/bin/bash
read -a shell_user -p "What is the name of the account you are on? "
awk -F: -v username="$shell_user" '$3 < 1000 && $NF != "/bin/false" && $NF != "/usr/sbin/nologin" && $NF != "/bin/sync" {print $0 > ("/home/" username "/Desktop/output.txt")}' /etc/passwd
echo "Report created on your desktop."
cat "/home/$shell_user/Desktop/output.txt"

USERS=$( awk -F: '$3 >= 1000 && $3 <2000 {print $0}' /etc/passwd)
read -a response -p "Would you like to remove a user, or change a shell? (remove/change) "
if [[ "$response" = "remove" || $response = "change" ]]; then
	userfound=false
	while [[ !"$userfound" ]];
		read -a user -p "Which user? "
		search= $(prinf '%s\n' "$USERS" | grep -o "$user")
		if [[ "$search" != "$user" ]]; then
			echo "User not found, please try again."
		else
			echo "User Found!"
		fi
		
	
	
	#sudo deluser --remove-home 
fi
