# Load the custom PL design. Stop loads the platform default bitstream.
. /usr/lib/personality/functions.sh

# 10_adi_unbind.sh does not bind the ADI drivers while this file exists.
PL_FLAG=/run/personality/$PERSONALITY_NAME.pl

case $1 in
    start)
        # CPU1 must not access the PL during the load.
        cpu1_stop || exit 1
        touch "$PL_FLAG" || exit 1
        fpga_load "$PERSONALITY_FW/fpga.bin" || exit 1
        ;;
    stop)
        # CPU1 must not access the PL during the load.
        cpu1_stop || exit 1
        fpga_load_default || exit 1
        rm -f "$PL_FLAG"
        ;;
esac
