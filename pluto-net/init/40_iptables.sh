# Forward ports of the Pluto to the Zephyr application on CPU1.
. /usr/lib/personality/functions.sh

# Address of the application (CONFIG_NET_CONFIG_MY_IPV4_ADDR).
ZEPHYR=192.168.3.2

case $1 in
    start)
        # RPC server (CONFIG_TCPRPCSERVER_PORT).
        port_forward_add 15201 $ZEPHYR:5201 || exit 1
        ;;
    stop)
        port_forward_remove
        ;;
esac
