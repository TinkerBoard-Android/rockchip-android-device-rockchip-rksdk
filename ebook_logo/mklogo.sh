if [ -z "$TARGET_DEVICE_DIR" ]; then TARGET_DEVICE_DIR=`get_build_var TARGET_DEVICE_DIR`; echo TARGET_DEVICE_DIR=$TARGET_DEVICE_DIR; fi
if [ -z "$TARGET_PRODUCT" ]; then TARGET_PRODUCT=`get_build_var TARGET_PRODUCT`; echo TARGET_PRODUCT=$TARGET_PRODUCT; fi
if [ -z "$IMAGE_PATH" ]; then IMAGE_PATH=rockdev/Image-$TARGET_PRODUCT; echo IMAGE_PATH=$IMAGE_PATH; fi

ebook_logo_py="device/rockchip/common/ebook_logo/ebook_logo.py"
rkcfa_core_py="device/rockchip/common/ebook_logo/rkcfa_core.py"
ebook_logo_tool="python $ebook_logo_py"
if [ -f $ebook_logo_py ] && [ -f $rkcfa_core_py ]; then
    EBOOK_PANEL_WIDTH=`get_build_var EBOOK_PANEL_WIDTH`; EBOOK_PANEL_WIDTH=${EBOOK_PANEL_WIDTH:-0}
    EBOOK_PANEL_HEIGHT=`get_build_var EBOOK_PANEL_HEIGHT`; EBOOK_PANEL_HEIGHT=${EBOOK_PANEL_HEIGHT:-0}
    EBOOK_PANEL_COLOR=`get_build_var EBOOK_PANEL_COLOR`; EBOOK_PANEL_COLOR=${EBOOK_PANEL_COLOR:-0}
    EBOOK_PANEL_ORIENTATION=`get_build_var EBOOK_PANEL_ORIENTATION`; EBOOK_PANEL_ORIENTATION=${EBOOK_PANEL_ORIENTATION:-0}
    EINK_LOGO_PATH=${TARGET_DEVICE_DIR}/eink_logo
    echo "create logo.img for uboot/charging/kernel logo"
    $ebook_logo_tool --uboot-logo $EINK_LOGO_PATH/uboot_logo/uboot.bmp --kernel-logo $EINK_LOGO_PATH/kernel_logo/kernel.bmp --charge-logo $EINK_LOGO_PATH/uboot_logo/battery_0.bmp $EINK_LOGO_PATH/uboot_logo/battery_1.bmp $EINK_LOGO_PATH/uboot_logo/battery_2.bmp $EINK_LOGO_PATH/uboot_logo/battery_3.bmp $EINK_LOGO_PATH/uboot_logo/battery_4.bmp $EINK_LOGO_PATH/uboot_logo/battery_5.bmp $EINK_LOGO_PATH/uboot_logo/battery_fail.bmp --poweroff-logo $EINK_LOGO_PATH/uboot_logo/poweroff.bmp --orientation $EBOOK_PANEL_ORIENTATION --output $IMAGE_PATH/logo.img --screen-width $EBOOK_PANEL_WIDTH --screen-height $EBOOK_PANEL_HEIGHT --platform $EBOOK_PANEL_COLOR
fi
