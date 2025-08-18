
#!/bin/bash

# Storing user file in a variable
USER_DATA_FILE="users.csv"
DELIMITER=","
LOG_FILE="/var/log/user_onboarding_audit.log"

log() {
	local message="$1"
	local timestamp
	timestamp=$(date '+%d-%m-%Y %H:%M:%S')
	echo "[$timestamp] $message" | sudo tee -a "$LOG_FILE"
}


# Adding a DRY_RUN variable for testing
DRY_RUN=false

# Read all lines from the file and store them in an array
mapfile -t lines < $USER_DATA_FILE

echo "Reading from file: $USER_DATA_FILE"

# Loop through each line in users.csv
for ((i=1; i<${#lines[@]}; i++)); do
	line="${lines[$i]}"
	
	#  Split the input line using commas and split those lines into 3 variables
	IFS="$DELIMITER" read -r username groupname shell <<< "$line"
	
	# IF the username column contains an empty string then print a warning message, otherwise print data
	if [[ -z "$username" ]]; then
		echo "Warning: Empty username found on line $((i+1))"
		continue
	fi

	# Ensure that the shell path exists and is executable
	if [[ ! -x "$shell" ]]; then
		echo "Shell '$shell' is not a valid executable"
		continue
	fi
	
	# Checks if user exists on the system
	if ! getent passwd "$username" > /dev/null; then
		if [[ "$DRY_RUN" == true ]]; then
			log "[DRY_RUN] Would create user '$username' with shell '$shell'"
		else
			log "Creating user '$username'..."
			sudo useradd -m -s "$shell" "$username"
			if [[ $? -ne 0 ]]; then
				echo "Failed to create user '$username'"
				continue
			else
				log "User '$username' created successfully"
			fi
		fi
	fi
	
	# Check if  user exists andn updates user shell
	if [[ "$DRY_RUN" == true ]]; then
		log "[DRY_RUN] Would do: sudo usermod -s '$shell' '$username'"
	else
		log "Updating shell for user '$username' to '$shell'..."
		sudo usermod -s "$shell" "$username"
		if [[ $? -eq  0 ]]; then				# If the above command is successful then print successful message
			log "Shell updated for '$username'"
		else
			echo "Failed to update shell for '$username'"
		fi
	fi
	
	# Check if group exists and create group if it does not
	if ! getent group "$groupname" > /dev/null; then
		if [[ "$DRY_RUN" == true ]]; then
			log "[DRY_RUN] Would create group: '$groupname'"
		else
			log "Creating group: '$groupname'..."
			sudo groupadd "$groupname"
			if [[ $? -eq 0 ]]; then
				log "Group '$groupname' created successfully."
			else 
				echo "Failed to create group '$groupname'"
				continue
			fi	
		fi
	else
		echo "Group '$groupname' already exists"
	fi

	# Add user to the group
	if [[ "$DRY_RUN" == true ]]; then
		log "[DRY_RUN] Would add user '$username' to group '$groupname'"
	else 
		sudo usermod -aG "$groupname" "$username"
		log "Added user '$username' to group '$groupname'"
	fi
	
	# Gets absolute path to the users home directory
	home_dir=$(eval echo "~$username")
	
	# If the home directory does not exist then create one
	if [[ ! -d "$home_dir" ]]; then
		if [[ "$DRY_RUN" == true ]]; then
			log "[DRY_RUN] Would create home directory: $home_dir"
		else
			log "Creating home directory: $home_dir"
			sudo mkdir -p "$home_dir"
		fi
	fi

	if [[ "$DRY_RUN" == true ]]; then
		log "[DRY_RUN] Would set permissions 700 and ownership to '$username: $username' for $home_dir"
	else
		log "Fixing permissions and ownership for $home_dir"
		sudo chmod 700 $home_dir
		sudo chown "$username:$username" "$home_dir"
	fi

	project_dir="/opt/projects/$username"

	if [[ ! -d "$project_dir" ]]; then
		if [[ "$DRY_RUN" == true ]]; then
			log "[DRY_RUN] would create a project directory: $project_dir"
		else
			log "Creating project directory: $project_dir"
			sudo mkdir -p "$project_dir"
		fi
	fi

	if [[ "$DRY_RUN" == true ]]; then
		log "[DRY_RUN] Would set ownership to '$username:$username' and permissions to 750 for $project_dir"
	else
		log "Setting ownership to '$username:$username' and permissions to 750 for $project_dir"
		sudo chown "$username:$username" "$project_dir"
		sudo chmod 750 "$project_dir"
	fi
done

