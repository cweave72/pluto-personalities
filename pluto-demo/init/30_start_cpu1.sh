# Run the Zephyr application on CPU1.
. /usr/lib/personality/functions.sh

case $1 in
    start) cpu1_start "$PERSONALITY_FW/zephyr.elf" ;;
    stop)  cpu1_stop ;;
esac
