# Remove the ADI PL drivers of the stock device tree. The custom PL design
# does not have the ADI cores.
. /usr/lib/personality/functions.sh

# 20_load_fpga.sh makes this file while the custom PL design is loaded.
PL_FLAG=/run/personality/$PERSONALITY_NAME.pl

rc=0
case $1 in
    start)
        drv_unbind platform cf_axi_dds   79024000.cf-ad9361-dds-core-lpc || rc=1
        drv_unbind platform cf_axi_adc   79020000.cf-ad9361-lpc          || rc=1
        drv_unbind spi      ad9361       spi0.0                          || rc=1
        drv_unbind platform dma-axi-dmac 7c400000.dma-controller         || rc=1
        drv_unbind platform dma-axi-dmac 7c420000.dma-controller         || rc=1
        drv_unbind platform xiic-i2c     41600000.i2c                    || rc=1
        ;;
    stop)
        # A driver probe reads the ADI cores. Without the stock bitstream,
        # the read causes an external abort in the kernel.
        if [ -e "$PL_FLAG" ]; then
            log "stock bitstream not loaded, the ADI drivers stay unbound"
            exit 1
        fi
        drv_bind platform xiic-i2c     41600000.i2c                    || rc=1
        drv_bind platform dma-axi-dmac 7c420000.dma-controller         || rc=1
        drv_bind platform dma-axi-dmac 7c400000.dma-controller         || rc=1
        drv_bind spi      ad9361       spi0.0                          || rc=1
        drv_bind platform cf_axi_adc   79020000.cf-ad9361-lpc          || rc=1
        drv_bind platform cf_axi_dds   79024000.cf-ad9361-dds-core-lpc || rc=1
        ;;
esac
exit $rc
