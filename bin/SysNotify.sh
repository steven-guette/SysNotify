#!/bin/bash

ROOTPATH="$(dirname "$(dirname "$(readlink -f "$(realpath "${BASH_SOURCE[0]}")")")")"
readonly ROOTPATH

readonly SCRIPTS_PATH="$ROOTPATH/scripts"

readonly TO="whitecat.system@gmail.com"
readonly HOSTNAME="home-desktop"

. "$SCRIPTS_PATH/logger"
. "$SCRIPTS_PATH/display"

trim() {
	echo "$1" | xargs
}

get_param_status() {
	local -r param="$1"
	[ -n "$param" ] && echo "$param" || echo "non renseigné"
}

set_smtp_config() {
	while getopts ":s:t:m:" opt; do
		arg="$(trim "$OPTARG")"
		case $opt in
			s) 	SMTP_CONFIG["service"]="$arg" ;;
			t) 	SMTP_CONFIG["title"]="$arg" ;;
			m) 	SMTP_CONFIG["message"]="$arg" ;;
			\?)	display_error "Option invalide : $opt" >&2 ;;
			:) 	display_error "L'option $opt attend un argument" >&2 ;;
		esac
	done
}

declare -A SMTP_CONFIG
if [ "$#" -gt 2 ]; then
	set_smtp_config "$@"
else
	SMTP_CONFIG["service"]="$(trim "$1")"
    SMTP_CONFIG["message"]="$(trim "$2")"
fi

[ -n "${SMTP_CONFIG[service]}" ] && [ -n "${SMTP_CONFIG[message]}" ] || {
	err_msg="$(display_alert "Des paramètres obligatoires sont manquants.")"
	err_msg+="\n$(display_infos "- SERVICE : $(get_param_status "${SMTP_CONFIG[service]}")\n- MESSAGE : $(get_param_status "${SMTP_CONFIG[message]}")\n- TITRE   : $(get_param_status "${SMTP_CONFIG[title]}")")"
	err_msg+="\n\n$(display_infos "Utilisations:\nsysnotify <service> <message>\nsysnotify -s <service> [-t <titre>] -m <message>")"

	write_log "$err_msg"
	echo -e "$err_msg\n"
	exit 1
}

SUBJECT="$HOSTNAME :: ${SMTP_CONFIG[service]}"
BODY="${SMTP_CONFIG[message]}"

[ -n "${SMTP_CONFIG[title]}" ] && SUBJECT+=" [ ${SMTP_CONFIG[title]} ]"

readonly SUBJECT
readonly BODY

if ! send_result=$(echo -e "Subject: $SUBJECT\n\n$BODY" | msmtp "$TO" 2>&1); then
	err_msg="$(display_alert "Une erreur est survenue durant l'envois d'un mail du système.")\n$(display_infos "- SUJET : $SUBJECT\n- CORPS : $BODY")\n\n$(display_error "Erreur :\n$send_result")"
	write_log "$err_msg"
	echo -e "$err_msg\n"
	exit 1
fi

write_log "$(display_success "Une nouvelle transmission a été effectuée.")\n$(display_infos "- SUJET : $SUBJECT\n- CORPS : $BODY")"
echo -e "$(display_success "Transmission effectuée.")\n"
exit 0
